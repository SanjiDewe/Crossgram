import json
from datetime import UTC, datetime, timedelta
from decimal import Decimal
from uuid import UUID, uuid4

import httpx
import pytest
from cryptography.hazmat.primitives.asymmetric.ed25519 import Ed25519PrivateKey
from httpx import ASGITransport, AsyncClient
from sqlalchemy import create_engine, select
from sqlalchemy.orm import sessionmaker
from sqlalchemy.pool import StaticPool

from sanovabase.api.app import create_app
from sanovabase.api.auth_runtime import AuthRuntime
from sanovabase.db.base import Base
from sanovabase.db.models import (
    AdminAudit,
    AdminBotUpdate,
    PaidEntitlement,
    PaymentInvoice,
    PaymentTransaction,
    PaymentVerification,
    QuotaBalance,
    Subscription,
    SupportCase,
    User,
)
from sanovabase.payment.contracts import ChainVerificationEvidence
from sanovabase.subscription.subscription_service import activate_verified_purchase

OWNER_ID = 1122334455
ADMIN_HEADER_VALUE = "test-webhook-credential"
BOT_API_VALUE = "123456:test-bot-api-value"
TEST_ASSET_IDENTIFIER = "0xasset-contract"


class BotRecorder:
    def __init__(self) -> None:
        self.requests: list[httpx.Request] = []
        self.status_code = 200
        self.response_body: object = {"ok": True, "result": {"message_id": 1}}

    def __call__(self, request: httpx.Request) -> httpx.Response:
        self.requests.append(request)
        return httpx.Response(self.status_code, json=self.response_body)

    @property
    def messages(self) -> list[str]:
        return [json.loads(request.content)["text"] for request in self.requests]


class AdminChainProvider:
    async def verify(self, transaction_hash: str) -> ChainVerificationEvidence:
        return ChainVerificationEvidence(
            trusted_source="configured-admin-provider",
            source_reference=f"admin-recheck:{transaction_hash}",
            provider_status="COMPLETE",
            finality_confirmed=True,
            transaction_hash=transaction_hash,
            network="ethereum-mainnet",
            asset="USDC",
            token_contract=TEST_ASSET_IDENTIFIER,
            recipient_address="0xowner",
            received_amount=Decimal("10"),
        )


@pytest.fixture
def admin_api_context() -> tuple[AuthRuntime, BotRecorder, PaymentInvoice]:
    engine = create_engine(
        "sqlite+pysqlite:///:memory:",
        connect_args={"check_same_thread": False},
        poolclass=StaticPool,
    )
    Base.metadata.create_all(engine)
    factory = sessionmaker(engine, expire_on_commit=False)
    now = datetime.now(UTC)
    with factory.begin() as session:
        user = User(
            oidc_subject=f"admin-api-{uuid4()}",
            telegram_user_id=4321,
            created_at=now,
        )
        session.add(user)
        session.flush()
        invoice = PaymentInvoice(
            user_id=user.id,
            subscription_id=None,
            plan_code="sanovabase_7d",
            status="manual_review",
            completion_mode=None,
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
            completed_at=None,
        )
        session.add(invoice)
    recorder = BotRecorder()
    runtime = AuthRuntime(
        session_factory=factory,
        http=httpx.AsyncClient(transport=httpx.MockTransport(recorder)),
        signing_key=Ed25519PrivateKey.generate(),
        oidc_client_id="123456789",
        oidc_client_secret="test-oidc-credential",  # noqa: S106
        allowed_redirect_uris=frozenset({"sanovabase://auth/callback"}),
        issuer="https://api.sanovabase.test",
        audience="sanovabase-client",
        admin_bot_token=BOT_API_VALUE,
        admin_bot_webhook_secret=ADMIN_HEADER_VALUE,
        owner_telegram_user_id=OWNER_ID,
        engine=engine,
    )
    return runtime, recorder, invoice


def _update(
    *,
    text: str,
    update_id: int = 100,
    sender_id: int = OWNER_ID,
    chat_type: str = "private",
) -> dict[str, object]:
    return {
        "update_id": update_id,
        "message": {
            "from": {"id": sender_id},
            "chat": {"id": sender_id, "type": chat_type},
            "text": text,
        },
    }


async def test_webhook_secret_is_required_before_processing_update(
    admin_api_context: tuple[AuthRuntime, BotRecorder, PaymentInvoice],
) -> None:
    runtime, recorder, _ = admin_api_context
    transport = ASGITransport(app=create_app(auth_runtime=runtime))
    async with AsyncClient(transport=transport, base_url="http://test") as client:
        response = await client.post("/v1/admin-bot/webhook", json=_update(text="/status"))
    assert response.status_code == 401
    assert recorder.requests == []


@pytest.mark.parametrize(
    ("sender_id", "chat_type"),
    [(OWNER_ID + 1, "private"), (OWNER_ID, "group")],
)
async def test_non_owner_or_non_private_updates_are_ignored_without_bot_reply(
    admin_api_context: tuple[AuthRuntime, BotRecorder, PaymentInvoice],
    sender_id: int,
    chat_type: str,
) -> None:
    runtime, recorder, _ = admin_api_context
    transport = ASGITransport(app=create_app(auth_runtime=runtime))
    async with AsyncClient(transport=transport, base_url="http://test") as client:
        response = await client.post(
            "/v1/admin-bot/webhook",
            headers={"X-Telegram-Bot-Api-Secret-Token": ADMIN_HEADER_VALUE},
            json=_update(text="/status", sender_id=sender_id, chat_type=chat_type),
        )
    assert response.status_code == 200
    assert response.json() == {"accepted": False}
    assert recorder.requests == []


async def test_owner_status_command_returns_only_operational_metadata(
    admin_api_context: tuple[AuthRuntime, BotRecorder, PaymentInvoice],
) -> None:
    runtime, recorder, _ = admin_api_context
    now = datetime.now(UTC)
    with runtime.session_factory.begin() as session:
        user = session.scalar(select(User))
        assert user is not None
        session.add(
            PaidEntitlement(
                user_id=user.id,
                plan_code="sanovabase_14d",
                activation_reference="status-paid-waiting",
                status="waiting_capacity",
                paid_at=now,
                promoted_at=None,
                promoted_subscription_id=None,
            )
        )
    transport = ASGITransport(app=create_app(auth_runtime=runtime))
    async with AsyncClient(transport=transport, base_url="http://test") as client:
        response = await client.post(
            "/v1/admin-bot/webhook",
            headers={"X-Telegram-Bot-Api-Secret-Token": ADMIN_HEADER_VALUE},
            json=_update(text="/status"),
        )
    assert response.status_code == 200
    assert response.json() == {"accepted": True}
    assert recorder.messages == [
        "Users: 1\nSubscription aktif: 0\nPaid waiting capacity: 1\nManual review: 1"
    ]
    outbound = recorder.requests[0]
    assert BOT_API_VALUE in str(outbound.url)
    assert json.loads(outbound.content)["chat_id"] == OWNER_ID


async def test_owner_help_and_user_metadata_commands_are_bounded_and_content_free(
    admin_api_context: tuple[AuthRuntime, BotRecorder, PaymentInvoice],
) -> None:
    runtime, recorder, invoice = admin_api_context
    now = datetime.now(UTC)
    with runtime.session_factory.begin() as session:
        subscription = activate_verified_purchase(
            session,
            user_id=invoice.user_id,
            plan_code="sanovabase_7d",
            activation_reference="admin-user-detail",
            now=now,
        )
        quota = session.scalar(
            select(QuotaBalance).where(QuotaBalance.subscription_id == subscription.id)
        )
        assert quota is not None
        quota.consumed_units = 25

    transport = ASGITransport(app=create_app(auth_runtime=runtime))
    headers = {"X-Telegram-Bot-Api-Secret-Token": ADMIN_HEADER_VALUE}
    async with AsyncClient(transport=transport, base_url="http://test") as client:
        await client.post(
            "/v1/admin-bot/webhook",
            headers=headers,
            json=_update(text="/help", update_id=110),
        )
        await client.post(
            "/v1/admin-bot/webhook",
            headers=headers,
            json=_update(text="/users", update_id=111),
        )
        await client.post(
            "/v1/admin-bot/webhook",
            headers=headers,
            json=_update(text="/user 4321", update_id=112),
        )

    assert "/invoice <invoice_id>" in recorder.messages[0]
    assert "Users: 1 (menampilkan maksimal 20 terbaru)" in recorder.messages[1]
    detail = recorder.messages[2]
    assert "Telegram User ID: 4321" in detail
    assert "sanovabase_7d | active" in detail
    assert "text_characters: limit" in detail
    assert "used 25" in detail
    assert "Invoices: manual_review=1" in detail
    assert "message" not in detail.lower()
    assert "translation" not in detail.lower()


async def test_owner_can_inspect_invoice_verification_metadata_and_audit(
    admin_api_context: tuple[AuthRuntime, BotRecorder, PaymentInvoice],
) -> None:
    runtime, recorder, invoice = admin_api_context
    now = datetime.now(UTC)
    with runtime.session_factory.begin() as session:
        transaction = PaymentTransaction(
            invoice_id=invoice.id,
            transaction_hash="0xadmin-inspect",
            first_seen_at=now,
        )
        session.add(transaction)
        session.flush()
        session.add(
            PaymentVerification(
                transaction_id=transaction.id,
                trusted_source="configured-test-provider",
                source_reference="admin-inspect-evidence",
                provider_status="COMPLETE",
                decision="manual_review",
                decision_reason="amount_mismatch",
                finality_confirmed=True,
                network=invoice.network,
                asset=invoice.asset,
                token_contract=invoice.token_contract,
                recipient_address=invoice.recipient_address,
                received_amount=Decimal("10.2"),
                checked_at=now,
            )
        )
        session.add(
            AdminAudit(
                actor_telegram_user_id=OWNER_ID,
                action="test_action",
                target_type="payment_invoice",
                target_id=invoice.id,
                confirmation_id=None,
                outcome="succeeded",
                occurred_at=now,
            )
        )

    transport = ASGITransport(app=create_app(auth_runtime=runtime))
    headers = {"X-Telegram-Bot-Api-Secret-Token": ADMIN_HEADER_VALUE}
    async with AsyncClient(transport=transport, base_url="http://test") as client:
        await client.post(
            "/v1/admin-bot/webhook",
            headers=headers,
            json=_update(text=f"/invoice {invoice.id}", update_id=120),
        )
        await client.post(
            "/v1/admin-bot/webhook",
            headers=headers,
            json=_update(text="/audit", update_id=121),
        )

    invoice_detail = recorder.messages[0]
    assert "Transaction: 0xadmin-inspect" in invoice_detail
    assert "Verification: manual_review (amount_mismatch)" in invoice_detail
    assert "Provider status/finality: COMPLETE / True" in invoice_detail
    assert "configured-test-provider" not in invoice_detail
    assert "admin-inspect-evidence" not in invoice_detail
    audit = recorder.messages[1]
    assert "Admin audit: 1" in audit
    assert "test_action" in audit
    assert str(invoice.id) in audit


async def test_owner_support_case_workflow_stores_metadata_only_and_audits_changes(
    admin_api_context: tuple[AuthRuntime, BotRecorder, PaymentInvoice],
) -> None:
    runtime, recorder, _ = admin_api_context
    transport = ASGITransport(app=create_app(auth_runtime=runtime))
    headers = {"X-Telegram-Bot-Api-Secret-Token": ADMIN_HEADER_VALUE}
    async with AsyncClient(transport=transport, base_url="http://test") as client:
        created = await client.post(
            "/v1/admin-bot/webhook",
            headers=headers,
            json=_update(text="/case_new 4321 payment", update_id=130),
        )
        case_id = recorder.messages[-1].split(": ", 1)[1].split(" | ", 1)[0]
        listed = await client.post(
            "/v1/admin-bot/webhook",
            headers=headers,
            json=_update(text="/cases", update_id=131),
        )
        detail = await client.post(
            "/v1/admin-bot/webhook",
            headers=headers,
            json=_update(text=f"/case {case_id}", update_id=132),
        )
        status = await client.post(
            "/v1/admin-bot/webhook",
            headers=headers,
            json=_update(text=f"/case_status {case_id} in_progress", update_id=133),
        )
        note = await client.post(
            "/v1/admin-bot/webhook",
            headers=headers,
            json=_update(
                text=f"/case_note {case_id} verified invoice metadata",
                update_id=134,
            ),
        )
        action = await client.post(
            "/v1/admin-bot/webhook",
            headers=headers,
            json=_update(
                text=f"/case_action {case_id} requested manual review",
                update_id=135,
            ),
        )
        outcome = await client.post(
            "/v1/admin-bot/webhook",
            headers=headers,
            json=_update(
                text=f"/case_outcome {case_id} review pending",
                update_id=136,
            ),
        )

    assert created.status_code == listed.status_code == detail.status_code == 200
    assert (
        status.status_code == note.status_code == action.status_code == outcome.status_code == 200
    )
    assert f"{case_id} | user 4321 | payment | open" in recorder.messages[1]
    assert "Category/status: payment / open" in recorder.messages[2]
    assert recorder.messages[3] == f"Support case {case_id}: in_progress"
    assert recorder.messages[4] == f"Catatan support case {case_id} disimpan."
    assert recorder.messages[5] == f"Tindakan support case {case_id} disimpan."
    assert recorder.messages[6] == f"Hasil support case {case_id} disimpan."
    with runtime.session_factory() as session:
        case = session.get(SupportCase, UUID(case_id))
        assert case is not None
        assert case.status == "in_progress"
        assert case.admin_note == "verified invoice metadata"
        assert case.action_taken == "requested manual review"
        assert case.outcome == "review pending"
        audits = session.scalars(select(AdminAudit)).all()
        assert len(audits) == 5
        assert all(item.target_type == "support_case" for item in audits)


@pytest.mark.parametrize("command", ["/user invalid", "/user -1", "/invoice invalid"])
async def test_owner_metadata_commands_reject_invalid_identifiers(
    admin_api_context: tuple[AuthRuntime, BotRecorder, PaymentInvoice],
    command: str,
) -> None:
    runtime, recorder, _ = admin_api_context
    transport = ASGITransport(app=create_app(auth_runtime=runtime))
    async with AsyncClient(transport=transport, base_url="http://test") as client:
        response = await client.post(
            "/v1/admin-bot/webhook",
            headers={"X-Telegram-Bot-Api-Secret-Token": ADMIN_HEADER_VALUE},
            json=_update(text=command),
        )
    assert response.status_code == 200
    assert "tidak valid" in recorder.messages[0]


async def test_owner_can_inspect_bounded_paid_waiting_fifo_without_user_content(
    admin_api_context: tuple[AuthRuntime, BotRecorder, PaymentInvoice],
) -> None:
    runtime, recorder, _ = admin_api_context
    now = datetime.now(UTC)
    with runtime.session_factory.begin() as session:
        user = session.scalar(select(User))
        assert user is not None
        first = PaidEntitlement(
            user_id=user.id,
            plan_code="sanovabase_14d",
            activation_reference="owner-view-first",
            status="waiting_capacity",
            paid_at=now,
            promoted_at=None,
            promoted_subscription_id=None,
        )
        second = PaidEntitlement(
            user_id=user.id,
            plan_code="sanovabase_30d",
            activation_reference="owner-view-second",
            status="waiting_capacity",
            paid_at=now + timedelta(seconds=1),
            promoted_at=None,
            promoted_subscription_id=None,
        )
        session.add_all([first, second])

    transport = ASGITransport(app=create_app(auth_runtime=runtime))
    async with AsyncClient(transport=transport, base_url="http://test") as client:
        response = await client.post(
            "/v1/admin-bot/webhook",
            headers={"X-Telegram-Bot-Api-Secret-Token": ADMIN_HEADER_VALUE},
            json=_update(text="/paid_waiting"),
        )

    assert response.status_code == 200
    message = recorder.messages[0]
    assert message.startswith("Paid waiting capacity: 2")
    assert message.index("sanovabase_14d") < message.index("sanovabase_30d")
    assert str(first.id) in message
    assert str(second.id) in message
    assert "owner-view-first" not in message
    assert "owner-view-second" not in message


async def test_reconciliation_command_fails_closed_when_provider_is_unconfigured(
    admin_api_context: tuple[AuthRuntime, BotRecorder, PaymentInvoice],
) -> None:
    runtime, recorder, _ = admin_api_context
    transport = ASGITransport(app=create_app(auth_runtime=runtime))
    async with AsyncClient(transport=transport, base_url="http://test") as client:
        response = await client.post(
            "/v1/admin-bot/webhook",
            headers={"X-Telegram-Bot-Api-Secret-Token": ADMIN_HEADER_VALUE},
            json=_update(text="/reconcile_known"),
        )
    assert response.status_code == 200
    assert recorder.messages == [
        "Reconciliation provider belum dikonfigurasi. Tidak ada perubahan."
    ]


async def test_owner_reconciliation_command_activates_only_provider_verified_payment(
    admin_api_context: tuple[AuthRuntime, BotRecorder, PaymentInvoice],
) -> None:
    runtime, recorder, invoice = admin_api_context
    with runtime.session_factory.begin() as session:
        stored = session.get(PaymentInvoice, invoice.id)
        assert stored is not None
        stored.status = "expired"
        session.add(
            PaymentTransaction(
                invoice_id=stored.id,
                transaction_hash="0xadmin-known",
                first_seen_at=datetime.now(UTC),
            )
        )
    runtime.chain_verification_provider = AdminChainProvider()
    transport = ASGITransport(app=create_app(auth_runtime=runtime))
    async with AsyncClient(transport=transport, base_url="http://test") as client:
        response = await client.post(
            "/v1/admin-bot/webhook",
            headers={"X-Telegram-Bot-Api-Secret-Token": ADMIN_HEADER_VALUE},
            json=_update(text="/reconcile_known"),
        )

    assert response.status_code == 200
    assert "Reconciliation attempted: 1" in recorder.messages[0]
    assert "COMPLETE: 1" in recorder.messages[0]
    with runtime.session_factory() as session:
        refreshed = session.get(PaymentInvoice, invoice.id)
        assert refreshed is not None and refreshed.status == "complete"
        assert refreshed.completion_mode == "chain"
        assert session.scalar(select(Subscription)) is not None


async def test_two_step_manual_activation_uses_bot_confirmation_and_audit(
    admin_api_context: tuple[AuthRuntime, BotRecorder, PaymentInvoice],
) -> None:
    runtime, recorder, invoice = admin_api_context
    transport = ASGITransport(app=create_app(auth_runtime=runtime))
    headers = {"X-Telegram-Bot-Api-Secret-Token": ADMIN_HEADER_VALUE}
    async with AsyncClient(transport=transport, base_url="http://test") as client:
        prepare = await client.post(
            "/v1/admin-bot/webhook",
            headers=headers,
            json=_update(text=f"/manual_activate {invoice.id}"),
        )
        confirmation_command = recorder.messages[-1].splitlines()[-1]
        confirm = await client.post(
            "/v1/admin-bot/webhook",
            headers=headers,
            json=_update(text=confirmation_command, update_id=101),
        )

    assert prepare.status_code == 200
    assert confirm.status_code == 200
    assert "berhasil diaktifkan manual" in recorder.messages[-1]
    with runtime.session_factory() as session:
        refreshed = session.get(PaymentInvoice, invoice.id)
        assert refreshed is not None
        assert refreshed.status == "complete"
        assert refreshed.completion_mode == "manual"
        assert session.scalar(select(Subscription)) is not None
        assert session.scalar(select(AdminAudit)) is not None


async def test_manual_activation_reports_complete_payment_waiting_for_capacity(
    admin_api_context: tuple[AuthRuntime, BotRecorder, PaymentInvoice],
) -> None:
    runtime, recorder, invoice = admin_api_context
    now = datetime.now(UTC)
    with runtime.session_factory.begin() as session:
        for number in range(4):
            activate_verified_purchase(
                session,
                user_id=invoice.user_id,
                plan_code="sanovabase_7d",
                activation_reference=f"admin-capacity-{number}",
                now=now,
            )

    transport = ASGITransport(app=create_app(auth_runtime=runtime))
    headers = {"X-Telegram-Bot-Api-Secret-Token": ADMIN_HEADER_VALUE}
    async with AsyncClient(transport=transport, base_url="http://test") as client:
        await client.post(
            "/v1/admin-bot/webhook",
            headers=headers,
            json=_update(text=f"/manual_activate {invoice.id}"),
        )
        confirmation_command = recorder.messages[-1].splitlines()[-1]
        response = await client.post(
            "/v1/admin-bot/webhook",
            headers=headers,
            json=_update(text=confirmation_command, update_id=101),
        )

    assert response.status_code == 200
    assert "COMPLETE melalui manual activation" in recorder.messages[-1]
    assert "menunggu kapasitas" in recorder.messages[-1]
    with runtime.session_factory() as session:
        refreshed = session.get(PaymentInvoice, invoice.id)
        assert refreshed is not None
        assert refreshed.status == "complete"
        assert refreshed.subscription_id is None
        assert refreshed.paid_entitlement_id is not None
        entitlement = session.get(PaidEntitlement, refreshed.paid_entitlement_id)
        assert entitlement is not None
        assert entitlement.status == "waiting_capacity"


async def test_bot_failure_is_redacted_and_receipt_prevents_retry(
    admin_api_context: tuple[AuthRuntime, BotRecorder, PaymentInvoice],
) -> None:
    runtime, recorder, _ = admin_api_context
    recorder.status_code = 500
    recorder.response_body = {"ok": False, "description": "sensitive provider detail"}
    transport = ASGITransport(app=create_app(auth_runtime=runtime))
    async with AsyncClient(transport=transport, base_url="http://test") as client:
        response = await client.post(
            "/v1/admin-bot/webhook",
            headers={"X-Telegram-Bot-Api-Secret-Token": ADMIN_HEADER_VALUE},
            json=_update(text="/status"),
        )
    assert response.status_code == 200
    assert response.json() == {"accepted": True}
    response_text = response.text
    assert "sensitive provider detail" not in response_text
    assert BOT_API_VALUE not in response_text
    with runtime.session_factory() as session:
        receipt = session.get(AdminBotUpdate, 100)
        assert receipt is not None
        assert receipt.status == "delivery_failed"

    async with AsyncClient(transport=transport, base_url="http://test") as client:
        replay = await client.post(
            "/v1/admin-bot/webhook",
            headers={"X-Telegram-Bot-Api-Secret-Token": ADMIN_HEADER_VALUE},
            json=_update(text="/status"),
        )
    assert replay.status_code == 200
    assert len(recorder.requests) == 1


async def test_owner_can_inspect_and_retry_only_failed_reply(
    admin_api_context: tuple[AuthRuntime, BotRecorder, PaymentInvoice],
) -> None:
    runtime, recorder, _ = admin_api_context
    transport = ASGITransport(app=create_app(auth_runtime=runtime))
    headers = {"X-Telegram-Bot-Api-Secret-Token": ADMIN_HEADER_VALUE}
    recorder.status_code = 500
    async with AsyncClient(transport=transport, base_url="http://test") as client:
        original = await client.post(
            "/v1/admin-bot/webhook",
            headers=headers,
            json=_update(text="/case_new 4321 payment", update_id=140),
        )
        assert original.status_code == 200
        recorder.status_code = 200
        listed = await client.post(
            "/v1/admin-bot/webhook",
            headers=headers,
            json=_update(text="/deliveries", update_id=141),
        )
        assert listed.status_code == 200
        assert "140 /case_new delivery_failed" in recorder.messages[-1]
        assert "141 /deliveries" not in recorder.messages[-1]
        status = await client.post(
            "/v1/admin-bot/webhook",
            headers=headers,
            json=_update(text="/delivery 140", update_id=142),
        )
        assert status.status_code == 200
        assert "status delivery_failed" in recorder.messages[-1]
        retried = await client.post(
            "/v1/admin-bot/webhook",
            headers=headers,
            json=_update(text="/retry_reply 140", update_id=143),
        )
        assert retried.status_code == 200
        assert "140 (/case_new) selesai diproses" in recorder.messages[-1]
        replay = await client.post(
            "/v1/admin-bot/webhook",
            headers=headers,
            json=_update(text="/case_new 4321 payment", update_id=140),
        )
        assert replay.status_code == 200
    with runtime.session_factory() as session:
        cases = session.scalars(select(SupportCase)).all()
        receipt = session.get(AdminBotUpdate, 140)
        assert len(cases) == 1
        assert receipt is not None
        assert receipt.status == "acknowledged"


async def test_failed_retry_remains_available_without_repeating_action(
    admin_api_context: tuple[AuthRuntime, BotRecorder, PaymentInvoice],
) -> None:
    runtime, recorder, _ = admin_api_context
    transport = ASGITransport(app=create_app(auth_runtime=runtime))
    headers = {"X-Telegram-Bot-Api-Secret-Token": ADMIN_HEADER_VALUE}
    recorder.status_code = 500
    async with AsyncClient(transport=transport, base_url="http://test") as client:
        await client.post(
            "/v1/admin-bot/webhook", headers=headers,
            json=_update(text="/case_new 4321 payment", update_id=150),
        )
        retry = await client.post(
            "/v1/admin-bot/webhook", headers=headers,
            json=_update(text="/retry_reply 150", update_id=151),
        )
    assert retry.status_code == 200
    with runtime.session_factory() as session:
        assert len(session.scalars(select(SupportCase)).all()) == 1
        original = session.get(AdminBotUpdate, 150)
        assert original is not None
        assert original.status == "delivery_failed"


async def test_stale_pending_reply_can_be_acknowledged_without_original_token(
    admin_api_context: tuple[AuthRuntime, BotRecorder, PaymentInvoice],
) -> None:
    runtime, recorder, _ = admin_api_context
    old = datetime.now(UTC) - timedelta(minutes=3)
    with runtime.session_factory.begin() as session:
        session.add(
            AdminBotUpdate(
                update_id=160,
                actor_telegram_user_id=OWNER_ID,
                command_name="/manual_activate",
                status="reply_pending",
                received_at=old,
                finalized_at=old,
            )
        )
    transport = ASGITransport(app=create_app(auth_runtime=runtime))
    async with AsyncClient(transport=transport, base_url="http://test") as client:
        response = await client.post(
            "/v1/admin-bot/webhook",
            headers={"X-Telegram-Bot-Api-Secret-Token": ADMIN_HEADER_VALUE},
            json=_update(text="/retry_reply 160", update_id=161),
        )
    assert response.status_code == 200
    assert "160 (/manual_activate) selesai diproses" in recorder.messages[-1]
    assert "/confirm_manual_activate" not in recorder.messages[-1]
    with runtime.session_factory() as session:
        original = session.get(AdminBotUpdate, 160)
        assert original is not None
        assert original.status == "acknowledged"


async def test_failed_action_is_visible_but_not_retryable(
    admin_api_context: tuple[AuthRuntime, BotRecorder, PaymentInvoice],
    monkeypatch: pytest.MonkeyPatch,
) -> None:
    runtime, recorder, _ = admin_api_context

    async def fail_action(*_: object, **__: object) -> str:
        raise RuntimeError("simulated action failure")

    transport = ASGITransport(app=create_app(auth_runtime=runtime), raise_app_exceptions=False)
    async with AsyncClient(transport=transport, base_url="http://test") as client:
        with monkeypatch.context() as patch:
            patch.setattr("sanovabase.api.admin_bot_routes._execute_command", fail_action)
            failed = await client.post(
                "/v1/admin-bot/webhook",
                headers={"X-Telegram-Bot-Api-Secret-Token": ADMIN_HEADER_VALUE},
                json=_update(text="/status", update_id=170),
            )
        listed = await client.post(
            "/v1/admin-bot/webhook",
            headers={"X-Telegram-Bot-Api-Secret-Token": ADMIN_HEADER_VALUE},
            json=_update(text="/deliveries", update_id=171),
        )
        retried = await client.post(
            "/v1/admin-bot/webhook",
            headers={"X-Telegram-Bot-Api-Secret-Token": ADMIN_HEADER_VALUE},
            json=_update(text="/retry_reply 170", update_id=172),
        )
    assert failed.status_code == 500
    assert listed.status_code == 200
    assert "170 /status action_failed" in recorder.messages[-2]
    assert retried.status_code == 200
    assert "tidak tersedia untuk retry" in recorder.messages[-1]


async def test_legacy_receipt_is_visible_but_not_retryable(
    admin_api_context: tuple[AuthRuntime, BotRecorder, PaymentInvoice],
) -> None:
    runtime, recorder, _ = admin_api_context
    now = datetime.now(UTC)
    with runtime.session_factory.begin() as session:
        session.add(
            AdminBotUpdate(
                update_id=180,
                actor_telegram_user_id=OWNER_ID,
                command_name="/manual_activate",
                status="legacy_unknown",
                received_at=now,
                finalized_at=now,
            )
        )
    transport = ASGITransport(app=create_app(auth_runtime=runtime))
    headers = {"X-Telegram-Bot-Api-Secret-Token": ADMIN_HEADER_VALUE}
    async with AsyncClient(transport=transport, base_url="http://test") as client:
        listed = await client.post(
            "/v1/admin-bot/webhook", headers=headers,
            json=_update(text="/deliveries", update_id=181),
        )
        assert listed.status_code == 200
        assert "180 /manual_activate legacy_unknown" in recorder.messages[-1]
        retry = await client.post(
            "/v1/admin-bot/webhook", headers=headers,
            json=_update(text="/retry_reply 180", update_id=182),
        )
    assert retry.status_code == 200
    assert "tidak tersedia untuk retry" in recorder.messages[-1]
    with runtime.session_factory() as session:
        receipt = session.get(AdminBotUpdate, 180)
        assert receipt is not None
        assert receipt.status == "legacy_unknown"


async def test_replayed_completed_update_does_not_duplicate_bot_reply(
    admin_api_context: tuple[AuthRuntime, BotRecorder, PaymentInvoice],
) -> None:
    runtime, recorder, _ = admin_api_context
    transport = ASGITransport(app=create_app(auth_runtime=runtime))
    headers = {"X-Telegram-Bot-Api-Secret-Token": ADMIN_HEADER_VALUE}
    async with AsyncClient(transport=transport, base_url="http://test") as client:
        first = await client.post(
            "/v1/admin-bot/webhook", headers=headers, json=_update(text="/status")
        )
        replay = await client.post(
            "/v1/admin-bot/webhook", headers=headers, json=_update(text="/status")
        )
    assert first.status_code == 200
    assert replay.status_code == 200
    assert len(recorder.requests) == 1
    with runtime.session_factory() as session:
        receipt = session.get(AdminBotUpdate, 100)
        assert receipt is not None and receipt.status == "completed"
