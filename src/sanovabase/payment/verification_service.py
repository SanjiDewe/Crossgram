"""Strict evaluation of trusted chain evidence against one invoice expectation."""

from sanovabase.payment.contracts import (
    ChainVerificationEvidence,
    PaymentDecision,
    PaymentDecisionCode,
    PaymentExpectation,
)


def evaluate_chain_payment(
    expectation: PaymentExpectation,
    evidence: ChainVerificationEvidence,
) -> PaymentDecision:
    """Return eligibility without mutating invoice or subscription state.

    Identifiers must already be canonicalized and validated by the configured
    network adapter. The core deliberately performs exact comparisons and never
    infers token identity from symbols alone.
    """

    if evidence.provider_status != "COMPLETE":
        return PaymentDecision(
            code=PaymentDecisionCode.NOT_FINAL,
            reason="provider_status_not_complete",
            transaction_hash=evidence.transaction_hash,
        )
    if not evidence.finality_confirmed:
        return PaymentDecision(
            code=PaymentDecisionCode.NOT_FINAL,
            reason="network_finality_not_confirmed",
            transaction_hash=evidence.transaction_hash,
        )
    expected_identity = (
        expectation.network,
        expectation.asset,
        expectation.token_contract,
        expectation.recipient_address,
    )
    actual_identity = (
        evidence.network,
        evidence.asset,
        evidence.token_contract,
        evidence.recipient_address,
    )
    if actual_identity != expected_identity:
        return PaymentDecision(
            code=PaymentDecisionCode.REJECTED,
            reason="payment_identity_mismatch",
            transaction_hash=evidence.transaction_hash,
        )
    if evidence.received_amount != expectation.expected_received_amount:
        return PaymentDecision(
            code=PaymentDecisionCode.MANUAL_REVIEW,
            reason=(
                "underpayment"
                if evidence.received_amount < expectation.expected_received_amount
                else "overpayment"
            ),
            transaction_hash=evidence.transaction_hash,
        )
    return PaymentDecision(
        code=PaymentDecisionCode.COMPLETE,
        reason="exact_match_and_final",
        transaction_hash=evidence.transaction_hash,
    )
