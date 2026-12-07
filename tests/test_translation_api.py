import base64
import hashlib
from datetime import UTC, datetime, timedelta

import httpx
import jwt
import pytest
from cryptography.hazmat.primitives.asymmetric.ed25519 import Ed25519PrivateKey
from httpx import ASGITransport, AsyncClient
from sqlalchemy import create_engine, select
from sqlalchemy.orm import sessionmaker
from sqlalchemy.pool import StaticPool

from sanovabase.ai.admission import AiAdmissionController
from sanovabase.ai.contracts import (
    ProviderUsageEvidence,
    TranslationRequest,
    TranslationResult,
)
from sanovabase.api.app import create_app
from sanovabase.api.auth_runtime import AuthRuntime
from sanovabase.db.base import Base
from sanovabase.db.models import (
    AiRequest,
    PaidEntitlement,
    QuotaBalance,
    Subscription,
    TrialDailyRequestUsage,
    UsageReservation,
    User,
)
from sanovabase.identity.device_service import replace_active_device
from sanovabase.identity.token_service import TokenPair, issue_token_session

ISSUER = "https://api.sanovabase.test"
AUDIENCE = "sanovabase-client"
CLIENT_CREDENTIAL = "test-client-credential"


class FakeTranslationProvider:
    def __init__(self) -> None:
        self.calls = 0

    async def translate(self, request: TranslationRequest) -> TranslationResult:
        self.calls += 1
        return TranslationResult(
            translated_text="pesan diterjemahkan",
            provider_request_id="fake-provider-request",
            model="fake-model",
            usage=ProviderUsageEvidence(
                source_characters=len(request.source_text),
                provider_input_tokens=5,
                provider_output_tokens=3,
                provider_total_tokens=8,
            ),
        )


def _b64(value: bytes) -> str:
    return base64.urlsafe_b64encode(value).rstrip(b"=").decode()


def _proof(
    device_key: Ed25519PrivateKey,
    pair: TokenPair,
    now: datetime,
    *,
    target: str = "/v1/translation/requests",
    jti: str = "translation-proof-jti",
    method: str = "POST",
) -> str:
    claims = jwt.decode(pair.access_token, options={"verify_signature": False})
    return jwt.encode(
        {
            "iat": int(now.timestamp()),
            "jti": jti,
            "htm": method,
            "htu": target,
            "ath": _b64(hashlib.sha256(pair.access_token.encode()).digest()),
            "sid": claims["sid"],
        },
        device_key,
        algorithm="EdDSA",
    )


@pytest.fixture
def translation_context() -> tuple[
    AuthRuntime,
    FakeTranslationProvider,
    Ed25519PrivateKey,
    TokenPair,
]:
    engine = create_engine(
        "sqlite+pysqlite:///:memory:",
        connect_args={"check_same_thread": False},
        poolclass=StaticPool,
    )
    Base.metadata.create_all(engine)
    factory = sessionmaker(engine, expire_on_commit=False)
    now = datetime.now(UTC)
    device_key = Ed25519PrivateKey.generate()
    signing_key = Ed25519PrivateKey.generate()
    with factory.begin() as session:
        user = User(oidc_subject="translation-api-user", telegram_user_id=5050, created_at=now)
        session.add(user)
        session.flush()
        binding = replace_active_device(
            session,
            user_id=user.id,
            public_key=device_key.public_key().public_bytes_raw(),
            now=now,
        )
        subscription = Subscription(
            user_id=user.id,
            plan_code="test-plan",
            status="active",
            starts_at=now - timedelta(minutes=1),
            ends_at=now + timedelta(days=7),
            queue_position=None,
            created_at=now,
        )
        session.add(subscription)
        session.flush()
        session.add(
            QuotaBalance(
                subscription_id=subscription.id,
                kind="text_characters",
                limit_units=100,
                consumed_units=0,
                reserved_units=0,
                updated_at=now,
            )
        )
        pair = issue_token_session(
            session,
            device_binding_id=binding.id,
            signing_key=signing_key,
            issuer=ISSUER,
            audience=AUDIENCE,
            now=now,
        )
    provider = FakeTranslationProvider()
    runtime = AuthRuntime(
        session_factory=factory,
        http=httpx.AsyncClient(transport=httpx.MockTransport(lambda _: httpx.Response(500))),
        signing_key=signing_key,
        oidc_client_id="123456789",
        oidc_client_secret=CLIENT_CREDENTIAL,
        allowed_redirect_uris=frozenset({"sanovabase://auth/callback"}),
        issuer=ISSUER,
        audience=AUDIENCE,
        translation_provider=provider,
        engine=engine,
    )
    return runtime, provider, device_key, pair


async def test_protected_translation_settles_quota_without_persisting_content(
    translation_context: tuple[
        AuthRuntime,
        FakeTranslationProvider,
        Ed25519PrivateKey,
        TokenPair,
    ],
) -> None:
    runtime, provider, device_key, pair = translation_context
    now = datetime.now(UTC)
    source = "private hello"
    translated = "pesan diterjemahkan"
    transport = ASGITransport(app=create_app(auth_runtime=runtime))
    async with AsyncClient(transport=transport, base_url="http://test") as client:
        response = await client.post(
            "/v1/translation/requests",
            headers={"Authorization": f"DPoP {pair.access_token}"},
            json={
                "request_key": "translation-api-1",
                "source_text": source,
                "target_language": "Indonesian",
                "proof": _proof(device_key, pair, now),
            },
        )
        status_response = await client.get(
            "/v1/translation/requests/translation-api-1",
            headers={
                "Authorization": f"DPoP {pair.access_token}",
                "DPoP": _proof(
                    device_key,
                    pair,
                    datetime.now(UTC),
                    target="/v1/translation/requests/translation-api-1",
                    jti="translation-status-proof",
                    method="GET",
                ),
            },
        )

    assert response.status_code == 200
    assert response.json()["translated_text"] == translated
    assert provider.calls == 1
    assert status_response.status_code == 200
    assert status_response.json()["status"] == "succeeded"
    assert status_response.json()["settled_characters"] == len(source)
    assert "translated_text" not in status_response.json()
    with runtime.session_factory() as session:
        reservation = session.scalar(select(UsageReservation))
        assert reservation is not None
        balance = session.scalar(
            select(QuotaBalance).where(QuotaBalance.subscription_id == reservation.subscription_id)
        )
        assert balance is not None
        assert reservation.status == "settled"
        assert balance.consumed_units == len(source)
        trial = session.scalar(
            select(Subscription).where(Subscription.plan_code == "sanovabase_free_trial")
        )
        assert trial is not None and trial.status == "trial_active"
        trial_text_balance = session.scalar(
            select(QuotaBalance).where(
                QuotaBalance.subscription_id == trial.id,
                QuotaBalance.kind == "text_characters",
            )
        )
        assert trial_text_balance is not None
        assert trial_text_balance.consumed_units == 0
        assert session.scalar(select(TrialDailyRequestUsage)) is None
        persisted = []
        for table in Base.metadata.sorted_tables:
            persisted.extend(session.execute(table.select()).all())
        database_text = repr(persisted)
        assert source not in database_text
        assert translated not in database_text


async def test_translation_provider_is_fail_closed_when_not_configured(
    translation_context: tuple[
        AuthRuntime,
        FakeTranslationProvider,
        Ed25519PrivateKey,
        TokenPair,
    ],
) -> None:
    runtime, _, device_key, pair = translation_context
    runtime.translation_provider = None
    transport = ASGITransport(app=create_app(auth_runtime=runtime))
    async with AsyncClient(transport=transport, base_url="http://test") as client:
        response = await client.post(
            "/v1/translation/requests",
            headers={"Authorization": f"DPoP {pair.access_token}"},
            json={
                "request_key": "translation-api-unconfigured",
                "source_text": "hello",
                "target_language": "Indonesian",
                "proof": _proof(device_key, pair, datetime.now(UTC)),
            },
        )
    assert response.status_code == 503


async def test_translation_endpoint_applies_backpressure_before_reserving_quota(
    translation_context: tuple[
        AuthRuntime,
        FakeTranslationProvider,
        Ed25519PrivateKey,
        TokenPair,
    ],
) -> None:
    runtime, provider, device_key, pair = translation_context
    runtime.ai_admission = AiAdmissionController(
        global_limit=1,
        per_user_limit=1,
        max_waiters=0,
        wait_timeout_seconds=1,
    )
    with runtime.session_factory() as session:
        user = session.scalar(select(User))
        assert user is not None
        user_id = user.id
    transport = ASGITransport(app=create_app(auth_runtime=runtime))
    async with runtime.ai_admission.slot(user_id):
        async with AsyncClient(transport=transport, base_url="http://test") as client:
            response = await client.post(
                "/v1/translation/requests",
                headers={"Authorization": f"DPoP {pair.access_token}"},
                json={
                    "request_key": "translation-backpressure",
                    "source_text": "hello",
                    "target_language": "Indonesian",
                    "proof": _proof(
                        device_key,
                        pair,
                        datetime.now(UTC),
                        jti="translation-backpressure-proof",
                    ),
                },
            )

    assert response.status_code == 429
    assert response.json() == {"detail": "AI capacity is temporarily busy"}
    assert provider.calls == 0
    with runtime.session_factory() as session:
        assert session.scalar(select(AiRequest)) is None
        reservation = session.scalar(select(UsageReservation))
        assert reservation is None


async def test_subscription_overview_is_path_bound_and_reports_remaining_quota(
    translation_context: tuple[
        AuthRuntime,
        FakeTranslationProvider,
        Ed25519PrivateKey,
        TokenPair,
    ],
) -> None:
    runtime, _, device_key, pair = translation_context
    target = "/v1/subscription"
    transport = ASGITransport(app=create_app(auth_runtime=runtime))
    async with AsyncClient(transport=transport, base_url="http://test") as client:
        response = await client.get(
            target,
            headers={
                "Authorization": f"DPoP {pair.access_token}",
                "DPoP": _proof(
                    device_key,
                    pair,
                    datetime.now(UTC),
                    target=target,
                    jti="subscription-overview-proof",
                    method="GET",
                ),
            },
        )

    assert response.status_code == 200
    payload = response.json()
    assert payload["queue_capacity"] == 3
    assert payload["queued"] == []
    assert payload["paid_waiting_capacity"] == []
    assert payload["active"]["plan_code"] == "test-plan"
    assert payload["trial"]["status"] == "eligible"
    assert payload["trial"]["quotas"][0]["remaining_units"] == 40_000
    assert payload["active"]["quotas"] == [
        {
            "kind": "text_characters",
            "limit_units": 100,
            "consumed_units": 0,
            "reserved_units": 0,
            "remaining_units": 100,
        }
    ]


async def test_trial_translation_applies_trial_limits_and_reports_usage(
    translation_context: tuple[
        AuthRuntime,
        FakeTranslationProvider,
        Ed25519PrivateKey,
        TokenPair,
    ],
) -> None:
    runtime, provider, device_key, pair = translation_context
    now = datetime.now(UTC)
    with runtime.session_factory.begin() as session:
        paid = session.scalar(select(Subscription).where(Subscription.status == "active"))
        assert paid is not None
        paid.ends_at = now - timedelta(seconds=1)

    target = "/v1/translation/requests"
    transport = ASGITransport(app=create_app(auth_runtime=runtime))
    async with AsyncClient(transport=transport, base_url="http://test") as client:
        rejected = await client.post(
            target,
            headers={"Authorization": f"DPoP {pair.access_token}"},
            json={
                "request_key": "trial-too-long",
                "source_text": "x" * 1_501,
                "target_language": "Indonesian",
                "proof": _proof(
                    device_key,
                    pair,
                    now,
                    jti="trial-too-long-proof",
                ),
            },
        )
        accepted = await client.post(
            target,
            headers={"Authorization": f"DPoP {pair.access_token}"},
            json={
                "request_key": "trial-text-accepted",
                "source_text": "hello",
                "target_language": "Indonesian",
                "proof": _proof(
                    device_key,
                    pair,
                    now,
                    jti="trial-text-accepted-proof",
                ),
            },
        )

    assert rejected.status_code == 422
    assert accepted.status_code == 200
    assert provider.calls == 1
    with runtime.session_factory() as session:
        trial = session.scalar(
            select(Subscription).where(Subscription.plan_code == "sanovabase_free_trial")
        )
        assert trial is not None and trial.status == "trial_active"
        text_balance = session.scalar(
            select(QuotaBalance).where(
                QuotaBalance.subscription_id == trial.id,
                QuotaBalance.kind == "text_characters",
            )
        )
        assert text_balance is not None
        assert text_balance.consumed_units == len("hello")
        daily = session.scalar(select(TrialDailyRequestUsage))
        assert daily is not None
        assert daily.kind == "text" and daily.request_count == 1


async def test_subscription_overview_reports_paid_capacity_waiting_fifo(
    translation_context: tuple[
        AuthRuntime,
        FakeTranslationProvider,
        Ed25519PrivateKey,
        TokenPair,
    ],
) -> None:
    runtime, _, device_key, pair = translation_context
    now = datetime.now(UTC)
    with runtime.session_factory.begin() as session:
        user = session.scalar(select(User))
        active = session.scalar(select(Subscription).where(Subscription.status == "active"))
        assert user is not None
        assert active is not None
        projected_start = active.ends_at
        for position in range(1, 4):
            session.add(
                Subscription(
                    user_id=user.id,
                    plan_code="sanovabase_7d",
                    activation_reference=f"api-capacity-{position}",
                    status="queued",
                    starts_at=projected_start,
                    ends_at=projected_start + timedelta(days=7),
                    queue_position=position,
                    created_at=now,
                )
            )
            projected_start += timedelta(days=7)
        session.add_all(
            [
                PaidEntitlement(
                    user_id=user.id,
                    plan_code="sanovabase_14d",
                    activation_reference="api-waiting-first",
                    status="waiting_capacity",
                    paid_at=now,
                    promoted_at=None,
                    promoted_subscription_id=None,
                ),
                PaidEntitlement(
                    user_id=user.id,
                    plan_code="sanovabase_30d",
                    activation_reference="api-waiting-second",
                    status="waiting_capacity",
                    paid_at=now + timedelta(seconds=1),
                    promoted_at=None,
                    promoted_subscription_id=None,
                ),
            ]
        )

    target = "/v1/subscription"
    transport = ASGITransport(app=create_app(auth_runtime=runtime))
    async with AsyncClient(transport=transport, base_url="http://test") as client:
        response = await client.get(
            target,
            headers={
                "Authorization": f"DPoP {pair.access_token}",
                "DPoP": _proof(
                    device_key,
                    pair,
                    now,
                    target=target,
                    jti="subscription-paid-waiting-proof",
                    method="GET",
                ),
            },
        )

    assert response.status_code == 200
    payload = response.json()
    assert len(payload["queued"]) == 3
    assert payload["paid_waiting_capacity"] == [
        {
            "plan_code": "sanovabase_14d",
            "paid_at": now.isoformat().replace("+00:00", "Z"),
            "waiting_position": 1,
        },
        {
            "plan_code": "sanovabase_30d",
            "paid_at": (now + timedelta(seconds=1)).isoformat().replace("+00:00", "Z"),
            "waiting_position": 2,
        },
    ]


async def test_cancel_endpoint_requires_owned_request_and_path_bound_proof(
    translation_context: tuple[
        AuthRuntime,
        FakeTranslationProvider,
        Ed25519PrivateKey,
        TokenPair,
    ],
) -> None:
    runtime, _, device_key, pair = translation_context
    now = datetime.now(UTC)
    request_key = "translation-cancel-api"
    with runtime.session_factory.begin() as session:
        subscription = session.scalar(select(Subscription))
        assert subscription is not None
        session.add(
            AiRequest(
                request_key=request_key,
                user_id=subscription.user_id,
                subscription_id=subscription.id,
                kind="translation",
                status="processing",
                provider_request_id=None,
                created_at=now,
                cancel_requested_at=None,
                finalized_at=None,
            )
        )
    target = f"/v1/translation/requests/{request_key}/cancel"
    transport = ASGITransport(app=create_app(auth_runtime=runtime))
    async with AsyncClient(transport=transport, base_url="http://test") as client:
        wrong_path = await client.post(
            target,
            headers={"Authorization": f"DPoP {pair.access_token}"},
            json={
                "proof": _proof(
                    device_key,
                    pair,
                    now,
                    target="/v1/translation/requests/wrong/cancel",
                    jti="wrong-cancel-path",
                )
            },
        )
        cancelled = await client.post(
            target,
            headers={"Authorization": f"DPoP {pair.access_token}"},
            json={
                "proof": _proof(
                    device_key,
                    pair,
                    now,
                    target=target,
                    jti="valid-cancel-path",
                )
            },
        )

    assert wrong_path.status_code == 401
    assert cancelled.status_code == 200
    assert cancelled.json() == {
        "request_key": request_key,
        "status": "cancel_requested",
    }
