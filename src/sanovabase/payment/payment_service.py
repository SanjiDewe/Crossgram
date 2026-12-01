"""Atomic persistence and subscription activation for trusted payment evidence."""

from datetime import datetime
from uuid import UUID

from sqlalchemy import select
from sqlalchemy.orm import Session

from sanovabase.db.models import (
    PaidEntitlement,
    PaymentInvoice,
    PaymentTransaction,
    PaymentVerification,
)
from sanovabase.payment.contracts import (
    ChainVerificationEvidence,
    PaymentDecision,
    PaymentDecisionCode,
    PaymentExpectation,
)
from sanovabase.payment.verification_service import evaluate_chain_payment
from sanovabase.subscription.subscription_service import activate_or_wait_verified_purchase


class PaymentInvoiceNotFoundError(LookupError):
    pass


class TransactionHashConflictError(RuntimeError):
    pass


class VerificationEvidenceConflictError(RuntimeError):
    pass


class InvoiceAlreadyCompletedError(RuntimeError):
    pass


class InvoiceRequiresManualReviewError(RuntimeError):
    pass


def record_payment_verification(
    session: Session,
    *,
    invoice_id: UUID,
    evidence: ChainVerificationEvidence,
    now: datetime,
) -> PaymentDecision:
    """Persist evidence and activate only an exact, final COMPLETE payment."""

    invoice = session.scalar(
        select(PaymentInvoice).where(PaymentInvoice.id == invoice_id).with_for_update()
    )
    if invoice is None:
        raise PaymentInvoiceNotFoundError(str(invoice_id))
    transaction = session.scalar(
        select(PaymentTransaction).where(
            PaymentTransaction.transaction_hash == evidence.transaction_hash
        )
    )
    if transaction is not None:
        if transaction.invoice_id != invoice_id:
            raise TransactionHashConflictError(evidence.transaction_hash)
    existing = session.scalar(
        select(PaymentVerification).where(
            PaymentVerification.source_reference == evidence.source_reference
        )
    )
    if existing is not None:
        if transaction is None or existing.transaction_id != transaction.id:
            raise VerificationEvidenceConflictError(evidence.source_reference)
        if not _same_evidence(existing, evidence):
            raise VerificationEvidenceConflictError(evidence.source_reference)
        return PaymentDecision(
            code=PaymentDecisionCode(existing.decision),
            reason=existing.decision_reason,
            transaction_hash=transaction.transaction_hash,
        )
    if invoice.status == "complete":
        raise InvoiceAlreadyCompletedError(str(invoice.id))
    if invoice.status in {"manual_review", "verification_failed"}:
        raise InvoiceRequiresManualReviewError(str(invoice.id))
    if transaction is None:
        transaction = PaymentTransaction(
            invoice_id=invoice.id,
            transaction_hash=evidence.transaction_hash,
            first_seen_at=now,
        )
        session.add(transaction)
        session.flush()

    decision = evaluate_chain_payment(
        PaymentExpectation(
            network=invoice.network,
            asset=invoice.asset,
            token_contract=invoice.token_contract,
            recipient_address=invoice.recipient_address,
            expected_received_amount=invoice.expected_received_amount,
        ),
        evidence,
    )
    session.add(
        PaymentVerification(
            transaction_id=transaction.id,
            trusted_source=evidence.trusted_source,
            source_reference=evidence.source_reference,
            provider_status=evidence.provider_status,
            decision=decision.code.value,
            decision_reason=decision.reason,
            finality_confirmed=evidence.finality_confirmed,
            network=evidence.network,
            asset=evidence.asset,
            token_contract=evidence.token_contract,
            recipient_address=evidence.recipient_address,
            received_amount=evidence.received_amount,
            checked_at=now,
        )
    )
    if decision.code is PaymentDecisionCode.COMPLETE:
        activation = activate_or_wait_verified_purchase(
            session,
            user_id=invoice.user_id,
            plan_code=invoice.plan_code,
            activation_reference=f"chain:{evidence.transaction_hash}",
            now=now,
        )
        if isinstance(activation, PaidEntitlement):
            invoice.paid_entitlement_id = activation.id
        else:
            invoice.subscription_id = activation.id
        invoice.status = "complete"
        invoice.completion_mode = "chain"
        invoice.completed_at = now
    elif decision.code is PaymentDecisionCode.MANUAL_REVIEW:
        invoice.status = "manual_review"
    elif decision.code is PaymentDecisionCode.REJECTED:
        invoice.status = "verification_failed"
    session.flush()
    return decision


def expire_due_invoices(
    session: Session,
    *,
    now: datetime,
    batch_size: int = 100,
) -> list[UUID]:
    """Mark pending invoices expired while leaving them reconcilable."""

    if not 1 <= batch_size <= 1000:
        raise ValueError("batch size must be between 1 and 1000")
    invoices = list(
        session.scalars(
            select(PaymentInvoice)
            .where(
                PaymentInvoice.status == "pending",
                PaymentInvoice.expires_at <= now,
            )
            .order_by(PaymentInvoice.expires_at, PaymentInvoice.id)
            .limit(batch_size)
            .with_for_update(skip_locked=True)
        )
    )
    for invoice in invoices:
        invoice.status = "expired"
    session.flush()
    return [invoice.id for invoice in invoices]


def _same_evidence(
    persisted: PaymentVerification,
    evidence: ChainVerificationEvidence,
) -> bool:
    return (
        persisted.trusted_source == evidence.trusted_source
        and persisted.source_reference == evidence.source_reference
        and persisted.provider_status == evidence.provider_status
        and persisted.finality_confirmed == evidence.finality_confirmed
        and persisted.network == evidence.network
        and persisted.asset == evidence.asset
        and persisted.token_contract == evidence.token_contract
        and persisted.recipient_address == evidence.recipient_address
        and persisted.received_amount == evidence.received_amount
    )
