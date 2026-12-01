from datetime import UTC, datetime, timedelta
from decimal import Decimal
from uuid import uuid4

import pytest
from sqlalchemy import create_engine
from sqlalchemy.orm import Session

from sanovabase.db.base import Base
from sanovabase.db.models import PaymentInvoice, User
from sanovabase.payment.contracts import VerifiedInvoiceQuote
from sanovabase.payment.invoice_service import (
    InvoiceCapacityFullError,
    InvoiceIssuanceConflictError,
    InvoiceQuoteInvalidError,
    issue_payment_invoice,
)
from sanovabase.subscription.subscription_service import activate_verified_purchase

TEST_ASSET_IDENTIFIER = "0xasset-contract"


@pytest.fixture
def invoice_state() -> tuple[Session, User, datetime]:
    engine = create_engine("sqlite+pysqlite:///:memory:")
    Base.metadata.create_all(engine)
    session = Session(engine)
    now = datetime.now(UTC)
    user = User(
        oidc_subject=f"invoice-user-{uuid4()}",
        telegram_user_id=8801,
        created_at=now,
    )
    session.add(user)
    session.commit()
    yield session, user, now
    session.close()


def _quote(
    now: datetime,
    *,
    plan_code: str = "sanovabase_7d",
    network: str = "ethereum-mainnet",
) -> VerifiedInvoiceQuote:
    return VerifiedInvoiceQuote(
        plan_code=plan_code,
        network=network,
        asset="USDC",
        token_contract=TEST_ASSET_IDENTIFIER,
        recipient_address="0xowner",
        fiat_currency="USD",
        fiat_amount=Decimal("10"),
        quoted_asset_per_fiat=Decimal("1"),
        expected_received_amount=Decimal("10"),
        network_fee_amount=Decimal("0.1"),
        transfer_amount=Decimal("10.1"),
        price_source="configured-test-source",
        observed_at=now - timedelta(seconds=5),
        valid_until=now + timedelta(seconds=30),
    )


def test_issue_invoice_snapshots_verified_quote_for_exactly_thirty_minutes(
    invoice_state: tuple[Session, User, datetime],
) -> None:
    session, user, now = invoice_state
    invoice = issue_payment_invoice(
        session,
        user_id=user.id,
        issuance_reference="invoice-request-1",
        quote=_quote(now),
        now=now,
    )
    assert invoice.transfer_amount == invoice.expected_received_amount + invoice.network_fee_amount
    session.commit()

    assert invoice.status == "pending"
    assert invoice.expires_at - invoice.created_at == timedelta(minutes=30)
    assert invoice.recipient_address == "0xowner"
    assert invoice.price_source == "configured-test-source"


def test_invoice_issuance_is_idempotent_and_rejects_request_key_rebinding(
    invoice_state: tuple[Session, User, datetime],
) -> None:
    session, user, now = invoice_state
    first = issue_payment_invoice(
        session,
        user_id=user.id,
        issuance_reference="invoice-idempotent",
        quote=_quote(now),
        now=now,
    )
    session.commit()
    repeated = issue_payment_invoice(
        session,
        user_id=user.id,
        issuance_reference="invoice-idempotent",
        quote=_quote(now + timedelta(seconds=1)),
        now=now + timedelta(seconds=1),
    )
    assert repeated.id == first.id
    assert session.query(PaymentInvoice).count() == 1

    with pytest.raises(InvoiceIssuanceConflictError):
        issue_payment_invoice(
            session,
            user_id=user.id,
            issuance_reference="invoice-idempotent",
            quote=_quote(now, network="polygon-mainnet"),
            now=now,
        )


def test_stale_or_future_quote_is_rejected(
    invoice_state: tuple[Session, User, datetime],
) -> None:
    session, user, now = invoice_state
    stale = _quote(now - timedelta(minutes=1))
    with pytest.raises(InvoiceQuoteInvalidError):
        issue_payment_invoice(
            session,
            user_id=user.id,
            issuance_reference="stale-quote",
            quote=stale,
            now=now,
        )


def test_new_invoice_is_rejected_before_payment_when_subscription_queue_is_full(
    invoice_state: tuple[Session, User, datetime],
) -> None:
    session, user, now = invoice_state
    for number in range(4):
        activate_verified_purchase(
            session,
            user_id=user.id,
            plan_code="sanovabase_7d",
            activation_reference=f"invoice-capacity-{number}",
            now=now,
        )
    session.commit()

    with pytest.raises(InvoiceCapacityFullError):
        issue_payment_invoice(
            session,
            user_id=user.id,
            issuance_reference="queue-full-invoice",
            quote=_quote(now),
            now=now,
        )
