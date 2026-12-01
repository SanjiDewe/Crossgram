"""Bounded reconciliation for known transaction hashes without content data."""

from dataclasses import dataclass
from datetime import datetime

from sqlalchemy import select
from sqlalchemy.orm import Session, sessionmaker

from sanovabase.db.models import PaymentInvoice, PaymentTransaction
from sanovabase.payment.contracts import (
    ChainVerificationProvider,
    ChainVerificationUnavailableError,
    PaymentDecisionCode,
)
from sanovabase.payment.payment_service import record_payment_verification


@dataclass(frozen=True, slots=True)
class ReconciliationSummary:
    attempted: int
    complete: int
    not_final: int
    manual_review: int
    rejected: int
    provider_unavailable: int


async def reconcile_known_payments(
    session_factory: sessionmaker[Session],
    *,
    provider: ChainVerificationProvider,
    now: datetime,
    batch_size: int = 100,
) -> ReconciliationSummary:
    if not 1 <= batch_size <= 500:
        raise ValueError("batch size must be between 1 and 500")
    with session_factory() as session:
        candidates = list(
            session.execute(
                select(PaymentTransaction.id, PaymentTransaction.transaction_hash)
                .join(PaymentInvoice, PaymentInvoice.id == PaymentTransaction.invoice_id)
                .where(PaymentInvoice.status.in_(("pending", "expired")))
                .order_by(PaymentTransaction.first_seen_at, PaymentTransaction.id)
                .limit(batch_size)
            )
        )
    counts = {code: 0 for code in PaymentDecisionCode}
    unavailable = 0
    for transaction_id, transaction_hash in candidates:
        try:
            evidence = await provider.verify(transaction_hash)
        except ChainVerificationUnavailableError:
            unavailable += 1
            continue
        with session_factory.begin() as session:
            transaction = session.get(PaymentTransaction, transaction_id)
            if transaction is None:
                continue
            decision = record_payment_verification(
                session,
                invoice_id=transaction.invoice_id,
                evidence=evidence,
                now=now,
            )
        counts[decision.code] += 1
    return ReconciliationSummary(
        attempted=len(candidates),
        complete=counts[PaymentDecisionCode.COMPLETE],
        not_final=counts[PaymentDecisionCode.NOT_FINAL],
        manual_review=counts[PaymentDecisionCode.MANUAL_REVIEW],
        rejected=counts[PaymentDecisionCode.REJECTED],
        provider_unavailable=unavailable,
    )
