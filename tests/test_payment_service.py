from dataclasses import replace
from datetime import UTC, datetime, timedelta
from decimal import Decimal
from uuid import uuid4

import pytest
from sqlalchemy import create_engine, select
from sqlalchemy.orm import Session

from sanovabase.db.base import Base
from sanovabase.db.models import (
    PaidEntitlement,
    PaymentInvoice,
    PaymentTransaction,
    PaymentVerification,
    QuotaBalance,
    Subscription,
    User,
)
from sanovabase.payment.contracts import ChainVerificationEvidence, PaymentDecisionCode
from sanovabase.payment.payment_service import (
    InvoiceAlreadyCompletedError,
    TransactionHashConflictError,
    VerificationEvidenceConflictError,
    expire_due_invoices,
    record_payment_verification,
)
from sanovabase.subscription.subscription_service import activate_verified_purchase

TEST_CONTRACT = "0xcanonical-contract"


@pytest.fixture
def payment_state() -> tuple[Session, User, PaymentInvoice, datetime]:
    engine = create_engine("sqlite+pysqlite:///:memory:")
    Base.metadata.create_all(engine)
    session = Session(engine)
    now = datetime.now(UTC)
    user = User(
        oidc_subject=f"payment-{uuid4()}",
        telegram_user_id=8080,
        created_at=now,
    )
    session.add(user)
    session.flush()
    invoice = _invoice(user, now=now)
    session.add(invoice)
    session.commit()
    yield session, user, invoice, now
    session.close()


def _invoice(user: User, *, now: datetime) -> PaymentInvoice:
    return PaymentInvoice(
        user_id=user.id,
        subscription_id=None,
        plan_code="sanovabase_7d",
        status="pending",
        network="ethereum-mainnet",
        asset="USDC",
        token_contract=TEST_CONTRACT,
        recipient_address="0xowner-address",
        fiat_currency="USD",
        # Deliberately synthetic; production package prices are not approved here.
        fiat_amount=Decimal("10.00000000"),
        quoted_asset_per_fiat=Decimal("0.800000000000000000"),
        expected_received_amount=Decimal("8.000000000000000000"),
        network_fee_amount=Decimal("0.100000000000000000"),
        transfer_amount=Decimal("8.100000000000000000"),
        price_source="configured-price-source",
        price_observed_at=now,
        created_at=now,
        expires_at=now + timedelta(minutes=30),
        completed_at=None,
    )


def _evidence(*, transaction_hash: str = "0xtransaction") -> ChainVerificationEvidence:
    return ChainVerificationEvidence(
        trusted_source="configured-indexer",
        source_reference=f"check:{transaction_hash}",
        provider_status="COMPLETE",
        finality_confirmed=True,
        transaction_hash=transaction_hash,
        network="ethereum-mainnet",
        asset="USDC",
        token_contract=TEST_CONTRACT,
        recipient_address="0xowner-address",
        received_amount=Decimal("8.000000000000000000"),
    )


def test_exact_final_payment_atomically_activates_subscription(
    payment_state: tuple[Session, User, PaymentInvoice, datetime],
) -> None:
    session, _, invoice, now = payment_state
    decision = record_payment_verification(
        session,
        invoice_id=invoice.id,
        evidence=_evidence(),
        now=now + timedelta(minutes=2),
    )
    session.commit()

    assert decision.code is PaymentDecisionCode.COMPLETE
    assert invoice.status == "complete"
    assert invoice.completed_at is not None
    subscription = session.scalar(select(Subscription))
    assert subscription is not None
    assert invoice.subscription_id == subscription.id
    assert subscription.activation_reference == "chain:0xtransaction"
    assert subscription.status == "active"
    balances = {item.kind: item for item in session.scalars(select(QuotaBalance))}
    assert balances["text_characters"].limit_units == 80_000
    assert balances["stt_seconds"].limit_units == 3_600


def test_valid_late_payment_after_invoice_expiry_still_activates(
    payment_state: tuple[Session, User, PaymentInvoice, datetime],
) -> None:
    session, _, invoice, now = payment_state
    invoice.status = "expired"
    session.commit()
    decision = record_payment_verification(
        session,
        invoice_id=invoice.id,
        evidence=_evidence(transaction_hash="0xlate"),
        now=now + timedelta(hours=3),
    )
    session.commit()

    assert decision.code is PaymentDecisionCode.COMPLETE
    assert invoice.status == "complete"
    assert session.scalar(select(Subscription)) is not None


def test_repeated_identical_webhook_is_idempotent(
    payment_state: tuple[Session, User, PaymentInvoice, datetime],
) -> None:
    session, _, invoice, now = payment_state
    evidence = _evidence(transaction_hash="0xrepeat")
    first = record_payment_verification(session, invoice_id=invoice.id, evidence=evidence, now=now)
    session.commit()
    repeated = record_payment_verification(
        session,
        invoice_id=invoice.id,
        evidence=evidence,
        now=now + timedelta(minutes=1),
    )
    session.commit()

    assert repeated == first
    assert session.query(PaymentVerification).count() == 1
    assert session.query(PaymentTransaction).count() == 1
    assert session.query(Subscription).count() == 1


@pytest.mark.parametrize(
    ("amount", "reason"),
    [(Decimal("7.999999999999999999"), "underpayment"), (Decimal("8.01"), "overpayment")],
)
def test_amount_difference_enters_manual_review_without_activation(
    payment_state: tuple[Session, User, PaymentInvoice, datetime],
    amount: Decimal,
    reason: str,
) -> None:
    session, _, invoice, now = payment_state
    decision = record_payment_verification(
        session,
        invoice_id=invoice.id,
        evidence=replace(_evidence(), received_amount=amount),
        now=now,
    )
    session.commit()

    assert decision.code is PaymentDecisionCode.MANUAL_REVIEW
    assert decision.reason == reason
    assert invoice.status == "manual_review"
    assert invoice.subscription_id is None
    assert session.scalar(select(Subscription)) is None


def test_identity_mismatch_is_persisted_as_failure_without_activation(
    payment_state: tuple[Session, User, PaymentInvoice, datetime],
) -> None:
    session, _, invoice, now = payment_state
    decision = record_payment_verification(
        session,
        invoice_id=invoice.id,
        evidence=replace(_evidence(), recipient_address="0xattacker"),
        now=now,
    )
    session.commit()

    assert decision.code is PaymentDecisionCode.REJECTED
    assert invoice.status == "verification_failed"
    assert session.scalar(select(Subscription)) is None


def test_nonfinal_status_does_not_change_expired_invoice_or_activate(
    payment_state: tuple[Session, User, PaymentInvoice, datetime],
) -> None:
    session, _, invoice, now = payment_state
    invoice.status = "expired"
    session.commit()
    decision = record_payment_verification(
        session,
        invoice_id=invoice.id,
        evidence=replace(
            _evidence(transaction_hash="0xpending"),
            provider_status="CONFIRMING",
            finality_confirmed=False,
        ),
        now=now,
    )
    session.commit()

    assert decision.code is PaymentDecisionCode.NOT_FINAL
    assert invoice.status == "expired"
    assert session.scalar(select(Subscription)) is None


def test_transaction_hash_cannot_pay_two_invoices(
    payment_state: tuple[Session, User, PaymentInvoice, datetime],
) -> None:
    session, user, first_invoice, now = payment_state
    second_invoice = _invoice(user, now=now + timedelta(seconds=1))
    session.add(second_invoice)
    session.commit()
    evidence = _evidence(transaction_hash="0xunique")
    record_payment_verification(session, invoice_id=first_invoice.id, evidence=evidence, now=now)
    session.commit()

    with pytest.raises(TransactionHashConflictError):
        record_payment_verification(
            session, invoice_id=second_invoice.id, evidence=evidence, now=now
        )


def test_replayed_hash_with_changed_evidence_is_rejected(
    payment_state: tuple[Session, User, PaymentInvoice, datetime],
) -> None:
    session, _, invoice, now = payment_state
    evidence = _evidence(transaction_hash="0ximmutable")
    record_payment_verification(session, invoice_id=invoice.id, evidence=evidence, now=now)
    session.commit()

    with pytest.raises(VerificationEvidenceConflictError):
        record_payment_verification(
            session,
            invoice_id=invoice.id,
            evidence=replace(evidence, provider_status="CONFIRMING"),
            now=now,
        )


def test_same_transaction_can_progress_from_confirming_to_complete(
    payment_state: tuple[Session, User, PaymentInvoice, datetime],
) -> None:
    session, _, invoice, now = payment_state
    pending = replace(
        _evidence(transaction_hash="0xprogress"),
        source_reference="check:progress:1",
        provider_status="CONFIRMING",
        finality_confirmed=False,
    )
    first = record_payment_verification(session, invoice_id=invoice.id, evidence=pending, now=now)
    session.commit()
    complete = replace(
        _evidence(transaction_hash="0xprogress"),
        source_reference="check:progress:2",
    )
    second = record_payment_verification(
        session,
        invoice_id=invoice.id,
        evidence=complete,
        now=now + timedelta(minutes=2),
    )
    session.commit()

    assert first.code is PaymentDecisionCode.NOT_FINAL
    assert second.code is PaymentDecisionCode.COMPLETE
    assert session.query(PaymentTransaction).count() == 1
    assert session.query(PaymentVerification).count() == 2
    assert session.query(Subscription).count() == 1


def test_completed_invoice_cannot_activate_again_with_another_transaction(
    payment_state: tuple[Session, User, PaymentInvoice, datetime],
) -> None:
    session, _, invoice, now = payment_state
    record_payment_verification(
        session,
        invoice_id=invoice.id,
        evidence=_evidence(transaction_hash="0xfirst-payment"),
        now=now,
    )
    session.commit()

    with pytest.raises(InvoiceAlreadyCompletedError):
        record_payment_verification(
            session,
            invoice_id=invoice.id,
            evidence=_evidence(transaction_hash="0xsecond-payment"),
            now=now + timedelta(minutes=1),
        )
    session.rollback()
    assert session.query(Subscription).count() == 1


def test_expiry_worker_marks_only_due_pending_invoices(
    payment_state: tuple[Session, User, PaymentInvoice, datetime],
) -> None:
    session, user, due, now = payment_state
    future = _invoice(user, now=now + timedelta(minutes=10))
    review = _invoice(user, now=now - timedelta(hours=1))
    review.status = "manual_review"
    session.add_all([future, review])
    session.commit()

    expired = expire_due_invoices(session, now=now + timedelta(minutes=31))
    session.commit()

    assert expired == [due.id]
    assert due.status == "expired"
    assert future.status == "pending"
    assert review.status == "manual_review"


def test_expiry_worker_enforces_bounded_batches(
    payment_state: tuple[Session, User, PaymentInvoice, datetime],
) -> None:
    session, _, _, now = payment_state
    with pytest.raises(ValueError):
        expire_due_invoices(session, now=now, batch_size=0)


def test_complete_payment_waits_for_capacity_without_exceeding_queue(
    payment_state: tuple[Session, User, PaymentInvoice, datetime],
) -> None:
    session, user, invoice, now = payment_state
    for number in range(4):
        activate_verified_purchase(
            session,
            user_id=user.id,
            plan_code="sanovabase_7d",
            activation_reference=f"preexisting-package-{number}",
            now=now,
        )
    session.commit()

    evidence = _evidence(transaction_hash="0xpaid-waiting")
    decision = record_payment_verification(
        session,
        invoice_id=invoice.id,
        evidence=evidence,
        now=now + timedelta(minutes=2),
    )
    session.commit()

    repeated = record_payment_verification(
        session,
        invoice_id=invoice.id,
        evidence=evidence,
        now=now + timedelta(minutes=3),
    )
    session.commit()

    assert decision.code is PaymentDecisionCode.COMPLETE
    assert repeated == decision
    assert invoice.status == "complete"
    assert invoice.subscription_id is None
    assert invoice.paid_entitlement_id is not None
    entitlement = session.get(PaidEntitlement, invoice.paid_entitlement_id)
    assert entitlement is not None
    assert entitlement.status == "waiting_capacity"
    assert session.query(PaidEntitlement).count() == 1
    assert session.query(Subscription).filter_by(status="queued").count() == 3
