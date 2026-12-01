from dataclasses import replace
from decimal import Decimal

import pytest

from sanovabase.payment.contracts import (
    ChainVerificationEvidence,
    PaymentDecisionCode,
    PaymentExpectation,
)
from sanovabase.payment.verification_service import evaluate_chain_payment

TEST_ASSET_IDENTIFIER = "0xcanonical-contract"


@pytest.fixture
def expectation() -> PaymentExpectation:
    return PaymentExpectation(
        network="ethereum-mainnet",
        asset="USDC",
        token_contract=TEST_ASSET_IDENTIFIER,
        recipient_address="0xowner-address",
        expected_received_amount=Decimal("25.123456"),
    )


@pytest.fixture
def complete_evidence() -> ChainVerificationEvidence:
    return ChainVerificationEvidence(
        trusted_source="configured-indexer",
        source_reference="provider-check-1",
        provider_status="COMPLETE",
        finality_confirmed=True,
        transaction_hash="0xtransaction",
        network="ethereum-mainnet",
        asset="USDC",
        token_contract=TEST_ASSET_IDENTIFIER,
        recipient_address="0xowner-address",
        received_amount=Decimal("25.123456"),
    )


def test_only_exact_complete_final_evidence_is_activation_eligible(
    expectation: PaymentExpectation,
    complete_evidence: ChainVerificationEvidence,
) -> None:
    decision = evaluate_chain_payment(expectation, complete_evidence)
    assert decision.code is PaymentDecisionCode.COMPLETE
    assert decision.activation_eligible is True


@pytest.mark.parametrize("status", ["complete", "PENDING", "CONFIRMING", "UNKNOWN"])
def test_every_status_other_than_exact_complete_is_not_final(
    expectation: PaymentExpectation,
    complete_evidence: ChainVerificationEvidence,
    status: str,
) -> None:
    decision = evaluate_chain_payment(
        expectation,
        replace(complete_evidence, provider_status=status),
    )
    assert decision.code is PaymentDecisionCode.NOT_FINAL
    assert decision.activation_eligible is False


def test_complete_without_network_finality_cannot_activate(
    expectation: PaymentExpectation,
    complete_evidence: ChainVerificationEvidence,
) -> None:
    decision = evaluate_chain_payment(
        expectation,
        replace(complete_evidence, finality_confirmed=False),
    )
    assert decision.code is PaymentDecisionCode.NOT_FINAL
    assert decision.reason == "network_finality_not_confirmed"


@pytest.mark.parametrize(
    ("field", "value"),
    [
        ("network", "polygon-mainnet"),
        ("asset", "USDT"),
        ("token_contract", "0xdifferent-contract"),
        ("recipient_address", "0xattacker-address"),
    ],
)
def test_identity_mismatch_is_rejected_not_activated(
    expectation: PaymentExpectation,
    complete_evidence: ChainVerificationEvidence,
    field: str,
    value: str,
) -> None:
    decision = evaluate_chain_payment(
        expectation,
        replace(complete_evidence, **{field: value}),
    )
    assert decision.code is PaymentDecisionCode.REJECTED
    assert decision.activation_eligible is False


@pytest.mark.parametrize(
    ("amount", "reason"),
    [(Decimal("25.123455"), "underpayment"), (Decimal("25.123457"), "overpayment")],
)
def test_any_amount_difference_requires_manual_owner_review(
    expectation: PaymentExpectation,
    complete_evidence: ChainVerificationEvidence,
    amount: Decimal,
    reason: str,
) -> None:
    decision = evaluate_chain_payment(
        expectation,
        replace(complete_evidence, received_amount=amount),
    )
    assert decision.code is PaymentDecisionCode.MANUAL_REVIEW
    assert decision.reason == reason
    assert decision.activation_eligible is False


def test_contracts_reject_non_finite_or_blank_metadata() -> None:
    with pytest.raises(ValueError):
        PaymentExpectation(
            network=" ",
            asset="USDC",
            token_contract=None,
            recipient_address="owner",
            expected_received_amount=Decimal("1"),
        )
    with pytest.raises(ValueError):
        PaymentExpectation(
            network="bitcoin-mainnet",
            asset="BTC",
            token_contract=None,
            recipient_address="owner",
            expected_received_amount=Decimal("NaN"),
        )
