from datetime import UTC, datetime, timedelta
from decimal import Decimal
from uuid import uuid4

import pytest
from sqlalchemy import create_engine, select
from sqlalchemy.orm import Session

from sanovabase.admin.admin_service import (
    MANUAL_ACTIVATE_INVOICE,
    AdminAuthorizationError,
    AdminConfirmationError,
    AdminPrincipal,
    authorize_owner_update,
    issue_confirmation,
    manually_activate_invoice,
)
from sanovabase.db.base import Base
from sanovabase.db.models import (
    AdminAudit,
    AdminConfirmation,
    PaymentInvoice,
    QuotaBalance,
    Subscription,
    User,
)

OWNER_ID = 987654321
TEST_ASSET_CONTRACT = "0xasset-contract"


@pytest.fixture
def admin_state() -> tuple[Session, User, PaymentInvoice, datetime]:
    engine = create_engine("sqlite+pysqlite:///:memory:")
    Base.metadata.create_all(engine)
    session = Session(engine)
    now = datetime.now(UTC)
    user = User(
        oidc_subject=f"admin-target-{uuid4()}",
        telegram_user_id=9090,
        created_at=now,
    )
    session.add(user)
    session.flush()
    invoice = PaymentInvoice(
        user_id=user.id,
        subscription_id=None,
        plan_code="sanovabase_14d",
        status="manual_review",
        completion_mode=None,
        network="ethereum-mainnet",
        asset="USDC",
        token_contract=TEST_ASSET_CONTRACT,
        recipient_address="0xowner",
        fiat_currency="USD",
        fiat_amount=Decimal("10"),
        quoted_asset_per_fiat=Decimal("1"),
        expected_received_amount=Decimal("10"),
        network_fee_amount=Decimal("0.1"),
        transfer_amount=Decimal("10.1"),
        price_source="test-price-source",
        price_observed_at=now,
        created_at=now,
        expires_at=now + timedelta(minutes=30),
        completed_at=None,
    )
    session.add(invoice)
    session.commit()
    yield session, user, invoice, now
    session.close()


def test_admin_authorization_requires_configured_numeric_owner_and_private_chat() -> None:
    principal = authorize_owner_update(
        configured_owner_telegram_user_id=OWNER_ID,
        sender_telegram_user_id=OWNER_ID,
        chat_type="private",
    )
    assert principal.telegram_user_id == OWNER_ID

    with pytest.raises(AdminAuthorizationError):
        authorize_owner_update(
            configured_owner_telegram_user_id=OWNER_ID,
            sender_telegram_user_id=OWNER_ID + 1,
            chat_type="private",
        )
    with pytest.raises(AdminAuthorizationError):
        authorize_owner_update(
            configured_owner_telegram_user_id=OWNER_ID,
            sender_telegram_user_id=OWNER_ID,
            chat_type="group",
        )
    with pytest.raises(AdminAuthorizationError):
        authorize_owner_update(
            configured_owner_telegram_user_id=None,
            sender_telegram_user_id=OWNER_ID,
            chat_type="private",
        )


def test_confirmation_persists_only_hash(
    admin_state: tuple[Session, User, PaymentInvoice, datetime],
) -> None:
    session, user, invoice, now = admin_state
    issued = issue_confirmation(
        session,
        principal=AdminPrincipal(OWNER_ID),
        user_id=user.id,
        action=MANUAL_ACTIVATE_INVOICE,
        target_type="payment_invoice",
        target_id=invoice.id,
        now=now,
    )
    session.commit()
    stored = session.get(AdminConfirmation, issued.id)
    assert stored is not None
    assert len(stored.token_hash) == 32
    assert issued.token.encode() != stored.token_hash
    assert issued.token not in repr(stored.__dict__)


def test_manual_activation_requires_confirmation_and_creates_safe_audit(
    admin_state: tuple[Session, User, PaymentInvoice, datetime],
) -> None:
    session, user, invoice, now = admin_state
    principal = AdminPrincipal(OWNER_ID)
    issued = issue_confirmation(
        session,
        principal=principal,
        user_id=user.id,
        action=MANUAL_ACTIVATE_INVOICE,
        target_type="payment_invoice",
        target_id=invoice.id,
        now=now,
    )
    session.commit()

    result = manually_activate_invoice(
        session,
        principal=principal,
        invoice_id=invoice.id,
        confirmation_token=issued.token,
        now=now + timedelta(seconds=10),
    )
    session.commit()

    assert result.status == "complete"
    assert result.completion_mode == "manual"
    subscription = session.scalar(select(Subscription))
    assert subscription is not None
    assert subscription.plan_code == "sanovabase_14d"
    assert subscription.activation_reference == f"manual-invoice:{invoice.id}"
    balances = {item.kind: item for item in session.scalars(select(QuotaBalance))}
    assert balances["text_characters"].limit_units == 160_000
    assert balances["stt_seconds"].limit_units == 7_200
    audit = session.scalar(select(AdminAudit))
    assert audit is not None
    assert audit.actor_telegram_user_id == OWNER_ID
    assert audit.action == MANUAL_ACTIVATE_INVOICE
    assert audit.target_id == invoice.id
    assert audit.outcome == "succeeded"


def test_confirmation_is_single_use(
    admin_state: tuple[Session, User, PaymentInvoice, datetime],
) -> None:
    session, user, invoice, now = admin_state
    principal = AdminPrincipal(OWNER_ID)
    issued = issue_confirmation(
        session,
        principal=principal,
        user_id=user.id,
        action=MANUAL_ACTIVATE_INVOICE,
        target_type="payment_invoice",
        target_id=invoice.id,
        now=now,
    )
    manually_activate_invoice(
        session,
        principal=principal,
        invoice_id=invoice.id,
        confirmation_token=issued.token,
        now=now + timedelta(seconds=1),
    )
    session.commit()

    with pytest.raises(AdminConfirmationError):
        manually_activate_invoice(
            session,
            principal=principal,
            invoice_id=invoice.id,
            confirmation_token=issued.token,
            now=now + timedelta(seconds=2),
        )


def test_expired_or_wrong_actor_confirmation_cannot_activate(
    admin_state: tuple[Session, User, PaymentInvoice, datetime],
) -> None:
    session, user, invoice, now = admin_state
    issued = issue_confirmation(
        session,
        principal=AdminPrincipal(OWNER_ID),
        user_id=user.id,
        action=MANUAL_ACTIVATE_INVOICE,
        target_type="payment_invoice",
        target_id=invoice.id,
        now=now,
        lifetime=timedelta(seconds=30),
    )
    session.commit()
    with pytest.raises(AdminConfirmationError):
        manually_activate_invoice(
            session,
            principal=AdminPrincipal(OWNER_ID + 1),
            invoice_id=invoice.id,
            confirmation_token=issued.token,
            now=now + timedelta(seconds=1),
        )
    with pytest.raises(AdminConfirmationError):
        manually_activate_invoice(
            session,
            principal=AdminPrincipal(OWNER_ID),
            invoice_id=invoice.id,
            confirmation_token=issued.token,
            now=now + timedelta(seconds=31),
        )
    assert session.scalar(select(Subscription)) is None
