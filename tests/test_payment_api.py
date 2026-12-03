import base64
import hashlib
from datetime import UTC, datetime, timedelta
from decimal import Decimal
from uuid import uuid4

import httpx
import jwt
import pytest
from cryptography.hazmat.primitives.asymmetric.ed25519 import Ed25519PrivateKey
from httpx import ASGITransport, AsyncClient
from sqlalchemy import create_engine
from sqlalchemy.orm import sessionmaker
from sqlalchemy.pool import StaticPool

from sanovabase.api.app import create_app
from sanovabase.api.auth_runtime import AuthRuntime
from sanovabase.db.base import Base
from sanovabase.db.models import (
    PaidEntitlement,
    PaymentInvoice,
    PaymentTransaction,
    User,
)
from sanovabase.identity.device_service import replace_active_device
from sanovabase.identity.token_service import issue_token_session
from sanovabase.payment.contracts import VerifiedInvoiceQuote, VerifiedPaymentRoute

ISSUER = "https://api.sanovabase.test"
AUDIENCE = "sanovabase-client"
TARGET = "/v1/payments/invoices"
OPTIONS_TARGET = "/v1/payments/options"
TEST_ASSET_IDENTIFIER = "0xtest-contract"
TEST_SOLANA_ASSET_IDENTIFIER = "solana-usdc-mint"


class FakeInvoiceQuoteProvider:
    def __init__(self, quote: VerifiedInvoiceQuote) -> None:
        self.value = quote
        self.calls = 0

    async def quote(
        self,
        *,
        plan_code: str,
        network: str,
        asset: str,
        now: datetime,
    ) -> VerifiedInvoiceQuote:
        self.calls += 1
        return self.value


class FakePaymentRouteCatalog:
    def __init__(self, routes: tuple[VerifiedPaymentRoute, ...]) -> None:
        self.routes = routes

    async def list_active_routes(self) -> tuple[VerifiedPaymentRoute, ...]:
        return self.routes


@pytest.fixture
def payment_api_context() -> tuple[
    AuthRuntime,
    Ed25519PrivateKey,
    str,
    PaymentInvoice,
    PaymentInvoice,
]:
    engine = create_engine(
        "sqlite+pysqlite:///:memory:",
        connect_args={"check_same_thread": False},
        poolclass=StaticPool,
    )
    Base.metadata.create_all(engine)
    factory = sessionmaker(engine, expire_on_commit=False)
    signing_key = Ed25519PrivateKey.generate()
    device_key = Ed25519PrivateKey.generate()
    now = datetime.now(UTC)
    with factory.begin() as session:
        user = User(
            oidc_subject=f"payment-api-{uuid4()}",
            telegram_user_id=7001,
            created_at=now,
        )
        other = User(
            oidc_subject=f"payment-api-other-{uuid4()}",
            telegram_user_id=7002,
            created_at=now,
        )
        session.add_all([user, other])
        session.flush()
        binding = replace_active_device(
            session,
            user_id=user.id,
            public_key=device_key.public_key().public_bytes_raw(),
            now=now,
        )
        pair = issue_token_session(
            session,
            device_binding_id=binding.id,
            signing_key=signing_key,
            issuer=ISSUER,
            audience=AUDIENCE,
            now=now,
        )
        waiting = PaidEntitlement(
            user_id=user.id,
            plan_code="sanovabase_14d",
            activation_reference="payment-api-waiting",
            status="waiting_capacity",
            paid_at=now,
            promoted_at=None,
            promoted_subscription_id=None,
        )
        session.add(waiting)
        session.flush()
        pending = _invoice(
            user_id=user.id,
            plan_code="sanovabase_7d",
            status="pending",
            now=now - timedelta(minutes=2),
        )
        complete = _invoice(
            user_id=user.id,
            plan_code="sanovabase_14d",
            status="complete",
            now=now - timedelta(minutes=1),
            paid_entitlement_id=waiting.id,
        )
        other_invoice = _invoice(
            user_id=other.id,
            plan_code="sanovabase_30d",
            status="pending",
            now=now,
        )
        session.add_all([pending, complete, other_invoice])
        session.flush()
        session.add(
            PaymentTransaction(
                invoice_id=complete.id,
                transaction_hash="0xowned-transaction",
                first_seen_at=now,
            )
        )
    runtime = AuthRuntime(
        session_factory=factory,
        http=httpx.AsyncClient(transport=httpx.MockTransport(lambda _: httpx.Response(500))),
        signing_key=signing_key,
        oidc_client_id="123456789",
        oidc_client_secret="test-client-credential",  # noqa: S106
        allowed_redirect_uris=frozenset({"sanovabase://auth/callback"}),
        issuer=ISSUER,
        audience=AUDIENCE,
        engine=engine,
    )
    return runtime, device_key, pair.access_token, pending, complete


def _invoice(
    *,
    user_id,
    plan_code: str,
    status: str,
    now: datetime,
    paid_entitlement_id=None,
) -> PaymentInvoice:
    is_complete = status == "complete"
    return PaymentInvoice(
        user_id=user_id,
        subscription_id=None,
        paid_entitlement_id=paid_entitlement_id,
        plan_code=plan_code,
        status=status,
        completion_mode="chain" if is_complete else None,
        network="ethereum-mainnet",
        asset="USDC",
        token_contract=TEST_ASSET_IDENTIFIER,
        recipient_address="0xowner",
        fiat_currency="USD",
        fiat_amount=Decimal("10"),
        quoted_asset_per_fiat=Decimal("1"),
        expected_received_amount=Decimal("10"),
        network_fee_amount=Decimal("0.1"),
        transfer_amount=Decimal("10.1"),
        price_source="test-source",
        price_observed_at=now,
        created_at=now,
        expires_at=now + timedelta(minutes=30),
        completed_at=now if is_complete else None,
    )


def _proof(
    device_key: Ed25519PrivateKey,
    access_token: str,
    *,
    jti: str,
    method: str = "GET",
    target: str = TARGET,
) -> str:
    claims = jwt.decode(access_token, options={"verify_signature": False})
    digest = base64.urlsafe_b64encode(hashlib.sha256(access_token.encode()).digest())
    return jwt.encode(
        {
            "iat": int(datetime.now(UTC).timestamp()),
            "jti": jti,
            "htm": method,
            "htu": target,
            "ath": digest.rstrip(b"=").decode(),
            "sid": claims["sid"],
        },
        device_key,
        algorithm="EdDSA",
    )


async def test_payment_options_exposes_only_verified_active_routes_and_approved_plans(
    payment_api_context: tuple[
        AuthRuntime,
        Ed25519PrivateKey,
        str,
        PaymentInvoice,
        PaymentInvoice,
    ],
) -> None:
    runtime, device_key, access_token, _, _ = payment_api_context
    runtime.payment_route_catalog_provider = FakePaymentRouteCatalog(
        (
            VerifiedPaymentRoute(
                network="solana-mainnet",
                asset="USDC",
                token_contract=TEST_SOLANA_ASSET_IDENTIFIER,
            ),
            VerifiedPaymentRoute(
                network="ethereum-mainnet",
                asset="USDC",
                token_contract=TEST_ASSET_IDENTIFIER,
            ),
        )
    )
    transport = ASGITransport(app=create_app(auth_runtime=runtime))
    headers = {
        "Authorization": f"DPoP {access_token}",
        "DPoP": _proof(
            device_key,
            access_token,
            jti="payment-options-proof",
            target=OPTIONS_TARGET,
        ),
    }

    async with AsyncClient(transport=transport, base_url="http://test") as client:
        response = await client.get(OPTIONS_TARGET, headers=headers)

    assert response.status_code == 200
    payload = response.json()
    assert [plan["code"] for plan in payload["plans"]] == [
        "sanovabase_7d",
        "sanovabase_14d",
        "sanovabase_30d",
    ]
    assert payload["plans"][0] == {
        "code": "sanovabase_7d",
        "duration_seconds": 604800,
        "text_character_quota": 80000,
        "stt_seconds_quota": 3600,
    }
    assert [(route["network"], route["asset"]) for route in payload["routes"]] == [
        ("ethereum-mainnet", "USDC"),
        ("solana-mainnet", "USDC"),
    ]
    assert "recipient_address" not in payload["routes"][0]


async def test_payment_options_fail_closed_without_verified_route_catalog(
    payment_api_context: tuple[
        AuthRuntime,
        Ed25519PrivateKey,
        str,
        PaymentInvoice,
        PaymentInvoice,
    ],
) -> None:
    runtime, device_key, access_token, _, _ = payment_api_context
    transport = ASGITransport(app=create_app(auth_runtime=runtime))
    headers = {
        "Authorization": f"DPoP {access_token}",
        "DPoP": _proof(
            device_key,
            access_token,
            jti="payment-options-unconfigured",
            target=OPTIONS_TARGET,
        ),
    }

    async with AsyncClient(transport=transport, base_url="http://test") as client:
        response = await client.get(OPTIONS_TARGET, headers=headers)

    assert response.status_code == 503


async def test_payment_history_is_owned_ordered_and_reports_waiting_entitlement(
    payment_api_context: tuple[
        AuthRuntime,
        Ed25519PrivateKey,
        str,
        PaymentInvoice,
        PaymentInvoice,
    ],
) -> None:
    runtime, device_key, access_token, pending, complete = payment_api_context
    transport = ASGITransport(app=create_app(auth_runtime=runtime))
    headers = {
        "Authorization": f"DPoP {access_token}",
        "DPoP": _proof(device_key, access_token, jti="payment-history-proof"),
    }
    async with AsyncClient(transport=transport, base_url="http://test") as client:
        response = await client.get(TARGET, headers=headers)
        replay = await client.get(TARGET, headers=headers)

    assert response.status_code == 200
    assert replay.status_code == 401
    payload = response.json()
    assert payload["invoice_validity_seconds"] == 1800
    assert payload["server_time"].endswith("Z")
    assert [item["id"] for item in payload["invoices"]] == [
        str(complete.id),
        str(pending.id),
    ]
    completed = payload["invoices"][0]
    assert completed["status"] == "complete"
    assert completed["entitlement_status"] == "paid_waiting_capacity"
    assert completed["waiting_position"] == 1
    assert completed["transaction_hashes"] == ["0xowned-transaction"]
    assert Decimal(completed["transfer_amount"]) == (
        Decimal(completed["expected_received_amount"]) + Decimal(completed["network_fee_amount"])
    )


async def test_payment_history_requires_dpop(
    payment_api_context: tuple[
        AuthRuntime,
        Ed25519PrivateKey,
        str,
        PaymentInvoice,
        PaymentInvoice,
    ],
) -> None:
    runtime, _, access_token, _, _ = payment_api_context
    transport = ASGITransport(app=create_app(auth_runtime=runtime))
    async with AsyncClient(transport=transport, base_url="http://test") as client:
        response = await client.get(
            TARGET,
            headers={"Authorization": f"DPoP {access_token}"},
        )
    assert response.status_code == 401


async def test_invoice_issuance_uses_verified_provider_and_is_retry_idempotent(
    payment_api_context: tuple[
        AuthRuntime,
        Ed25519PrivateKey,
        str,
        PaymentInvoice,
        PaymentInvoice,
    ],
) -> None:
    runtime, device_key, access_token, _, _ = payment_api_context
    now = datetime.now(UTC)
    provider = FakeInvoiceQuoteProvider(
        VerifiedInvoiceQuote(
            plan_code="sanovabase_7d",
            network="ethereum-mainnet",
            asset="USDC",
            token_contract=TEST_ASSET_IDENTIFIER,
            recipient_address="0xowner",
            fiat_currency="USD",
            fiat_amount=Decimal("10"),
            quoted_asset_per_fiat=Decimal("1"),
            expected_received_amount=Decimal("10"),
            network_fee_amount=Decimal("0.1"),
            transfer_amount=Decimal("10.1"),
            price_source="configured-source",
            observed_at=now - timedelta(seconds=1),
            valid_until=now + timedelta(minutes=1),
        )
    )
    runtime.invoice_quote_provider = provider
    transport = ASGITransport(app=create_app(auth_runtime=runtime))
    body = {
        "request_key": "api-invoice-idempotent",
        "plan_code": "sanovabase_7d",
        "network": "ethereum-mainnet",
        "asset": "USDC",
    }
    async with AsyncClient(transport=transport, base_url="http://test") as client:
        first = await client.post(
            TARGET,
            headers={"Authorization": f"DPoP {access_token}"},
            json={
                **body,
                "proof": _proof(
                    device_key,
                    access_token,
                    jti="invoice-issue-first",
                    method="POST",
                ),
            },
        )
        repeated = await client.post(
            TARGET,
            headers={"Authorization": f"DPoP {access_token}"},
            json={
                **body,
                "proof": _proof(
                    device_key,
                    access_token,
                    jti="invoice-issue-repeat",
                    method="POST",
                ),
            },
        )

    assert first.status_code == 201
    assert repeated.status_code == 201
    assert repeated.json()["id"] == first.json()["id"]
    assert provider.calls == 1
    assert first.json()["expires_at"] > first.json()["created_at"]
    with runtime.session_factory() as session:
        assert session.query(PaymentInvoice).count() == 4


async def test_invoice_issuance_fails_closed_without_quote_provider(
    payment_api_context: tuple[
        AuthRuntime,
        Ed25519PrivateKey,
        str,
        PaymentInvoice,
        PaymentInvoice,
    ],
) -> None:
    runtime, device_key, access_token, _, _ = payment_api_context
    transport = ASGITransport(app=create_app(auth_runtime=runtime))
    async with AsyncClient(transport=transport, base_url="http://test") as client:
        response = await client.post(
            TARGET,
            headers={"Authorization": f"DPoP {access_token}"},
            json={
                "request_key": "unconfigured-invoice",
                "plan_code": "sanovabase_7d",
                "network": "ethereum-mainnet",
                "asset": "USDC",
                "proof": _proof(
                    device_key,
                    access_token,
                    jti="invoice-unconfigured",
                    method="POST",
                ),
            },
        )
    assert response.status_code == 503
