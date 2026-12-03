"""Provider-neutral blockchain verification contracts."""

from dataclasses import dataclass
from datetime import datetime
from decimal import Decimal
from enum import StrEnum
from typing import Protocol


def _required(value: str, field: str) -> str:
    normalized = value.strip()
    if not normalized:
        raise ValueError(f"{field} must not be blank")
    return normalized


@dataclass(frozen=True, slots=True)
class PaymentExpectation:
    network: str
    asset: str
    token_contract: str | None
    recipient_address: str
    expected_received_amount: Decimal

    def __post_init__(self) -> None:
        object.__setattr__(self, "network", _required(self.network, "network"))
        object.__setattr__(self, "asset", _required(self.asset, "asset"))
        object.__setattr__(
            self, "recipient_address", _required(self.recipient_address, "recipient address")
        )
        if self.token_contract is not None:
            object.__setattr__(
                self,
                "token_contract",
                _required(self.token_contract, "token contract"),
            )
        if not self.expected_received_amount.is_finite() or self.expected_received_amount <= 0:
            raise ValueError("expected received amount must be finite and positive")


@dataclass(frozen=True, slots=True)
class ChainVerificationEvidence:
    trusted_source: str
    source_reference: str
    provider_status: str
    finality_confirmed: bool
    transaction_hash: str
    network: str
    asset: str
    token_contract: str | None
    recipient_address: str
    received_amount: Decimal

    def __post_init__(self) -> None:
        for field in (
            "trusted_source",
            "source_reference",
            "provider_status",
            "transaction_hash",
            "network",
            "asset",
            "recipient_address",
        ):
            object.__setattr__(self, field, _required(getattr(self, field), field))
        if self.token_contract is not None:
            object.__setattr__(
                self,
                "token_contract",
                _required(self.token_contract, "token contract"),
            )
        if not self.received_amount.is_finite() or self.received_amount < 0:
            raise ValueError("received amount must be finite and non-negative")


class PaymentDecisionCode(StrEnum):
    COMPLETE = "complete"
    NOT_FINAL = "not_final"
    MANUAL_REVIEW = "manual_review"
    REJECTED = "rejected"


@dataclass(frozen=True, slots=True)
class PaymentDecision:
    code: PaymentDecisionCode
    reason: str
    transaction_hash: str

    @property
    def activation_eligible(self) -> bool:
        return self.code is PaymentDecisionCode.COMPLETE


class ChainVerificationProvider(Protocol):
    async def verify(self, transaction_hash: str) -> ChainVerificationEvidence: ...


class ChainVerificationUnavailableError(RuntimeError):
    pass


@dataclass(frozen=True, slots=True)
class VerifiedInvoiceQuote:
    """Backend-verified price, route, wallet, and fee snapshot."""

    plan_code: str
    network: str
    asset: str
    token_contract: str | None
    recipient_address: str
    fiat_currency: str
    fiat_amount: Decimal
    quoted_asset_per_fiat: Decimal
    expected_received_amount: Decimal
    network_fee_amount: Decimal
    transfer_amount: Decimal
    price_source: str
    observed_at: datetime
    valid_until: datetime

    def __post_init__(self) -> None:
        for field in (
            "plan_code",
            "network",
            "asset",
            "recipient_address",
            "fiat_currency",
            "price_source",
        ):
            object.__setattr__(self, field, _required(getattr(self, field), field))
        if self.token_contract is not None:
            object.__setattr__(
                self,
                "token_contract",
                _required(self.token_contract, "token contract"),
            )
        for field in (
            "fiat_amount",
            "quoted_asset_per_fiat",
            "expected_received_amount",
            "transfer_amount",
        ):
            value = getattr(self, field)
            if not value.is_finite() or value <= 0:
                raise ValueError(f"{field} must be finite and positive")
        if not self.network_fee_amount.is_finite() or self.network_fee_amount < 0:
            raise ValueError("network_fee_amount must be finite and non-negative")
        if self.transfer_amount != self.expected_received_amount + self.network_fee_amount:
            raise ValueError("transfer amount must equal expected amount plus fee")
        if self.valid_until <= self.observed_at:
            raise ValueError("quote validity must end after observation")


class InvoiceQuoteUnavailableError(RuntimeError):
    pass


class PaymentRouteCatalogUnavailableError(RuntimeError):
    pass


@dataclass(frozen=True, slots=True)
class VerifiedPaymentRoute:
    """One Owner-configured and backend-verified payment choice."""

    network: str
    asset: str
    token_contract: str | None

    def __post_init__(self) -> None:
        object.__setattr__(self, "network", _required(self.network, "network"))
        object.__setattr__(self, "asset", _required(self.asset, "asset"))
        if self.token_contract is not None:
            object.__setattr__(
                self,
                "token_contract",
                _required(self.token_contract, "token contract"),
            )


class PaymentRouteCatalogProvider(Protocol):
    async def list_active_routes(self) -> tuple[VerifiedPaymentRoute, ...]: ...


class InvoiceQuoteProvider(Protocol):
    async def quote(
        self,
        *,
        plan_code: str,
        network: str,
        asset: str,
        now: datetime,
    ) -> VerifiedInvoiceQuote: ...
