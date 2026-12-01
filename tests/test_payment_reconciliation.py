from datetime import UTC, datetime, timedelta
from decimal import Decimal
from uuid import uuid4

import pytest
from sqlalchemy import create_engine, select
from sqlalchemy.orm import Session, sessionmaker
from sqlalchemy.pool import StaticPool

from sanovabase.db.base import Base
from sanovabase.db.models import PaymentInvoice, PaymentTransaction, Subscription, User
from sanovabase.payment.contracts import (
    ChainVerificationEvidence,
    ChainVerificationUnavailableError,
)
from sanovabase.payment.reconciliation_service import reconcile_known_payments

TEST_ASSET_IDENTIFIER = "0xasset-contract"


class EvidenceProvider:
    def __init__(self, evidence: ChainVerificationEvidence | Exception) -> None:
        self.evidence = evidence
        self.hashes: list[str] = []

    async def verify(self, transaction_hash: str) -> ChainVerificationEvidence:
        self.hashes.append(transaction_hash)
        if isinstance(self.evidence, Exception):
            raise self.evidence
        return self.evidence


@pytest.fixture
def reconciliation_state() -> tuple[
    sessionmaker[Session],
    PaymentInvoice,
    datetime,
]:
    engine = create_engine(
        "sqlite+pysqlite:///:memory:",
        connect_args={"check_same_thread": False},
        poolclass=StaticPool,
    )
    factory = sessionmaker(engine, expire_on_commit=False)
    Base.metadata.create_all(engine)
    now = datetime.now(UTC)
    with factory.begin() as session:
        user = User(
            oidc_subject=f"reconciliation-{uuid4()}",
            telegram_user_id=9901,
            created_at=now,
        )
        session.add(user)
        session.flush()
        invoice = PaymentInvoice(
            issuance_reference="reconciliation-invoice",
            user_id=user.id,
            subscription_id=None,
            paid_entitlement_id=None,
            plan_code="sanovabase_7d",
            status="expired",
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
            created_at=now - timedelta(hours=1),
            expires_at=now - timedelta(minutes=30),
            completed_at=None,
        )
        session.add(invoice)
        session.flush()
        session.add(
            PaymentTransaction(
                invoice_id=invoice.id,
                transaction_hash="0xknown-transaction",
                first_seen_at=now - timedelta(minutes=10),
            )
        )
    return factory, invoice, now


def _evidence(*, final: bool = True) -> ChainVerificationEvidence:
    return ChainVerificationEvidence(
        trusted_source="configured-chain-provider",
        source_reference=f"check-{uuid4()}",
        provider_status="COMPLETE" if final else "CONFIRMING",
        finality_confirmed=final,
        transaction_hash="0xknown-transaction",
        network="ethereum-mainnet",
        asset="USDC",
        token_contract=TEST_ASSET_IDENTIFIER,
        recipient_address="0xowner",
        received_amount=Decimal("10"),
    )


async def test_reconciliation_activates_exact_final_late_payment(
    reconciliation_state: tuple[sessionmaker[Session], PaymentInvoice, datetime],
) -> None:
    factory, invoice, now = reconciliation_state
    provider = EvidenceProvider(_evidence())

    summary = await reconcile_known_payments(factory, provider=provider, now=now)

    assert summary.attempted == 1
    assert summary.complete == 1
    assert summary.provider_unavailable == 0
    assert provider.hashes == ["0xknown-transaction"]
    with factory() as session:
        refreshed = session.get(PaymentInvoice, invoice.id)
        assert refreshed is not None and refreshed.status == "complete"
        assert session.scalar(select(Subscription)) is not None


async def test_reconciliation_preserves_nonfinal_invoice_for_later_retry(
    reconciliation_state: tuple[sessionmaker[Session], PaymentInvoice, datetime],
) -> None:
    factory, invoice, now = reconciliation_state
    summary = await reconcile_known_payments(
        factory,
        provider=EvidenceProvider(_evidence(final=False)),
        now=now,
    )

    assert summary.not_final == 1
    with factory() as session:
        refreshed = session.get(PaymentInvoice, invoice.id)
        assert refreshed is not None and refreshed.status == "expired"
        assert session.scalar(select(Subscription)) is None


async def test_provider_outage_is_counted_without_mutating_invoice(
    reconciliation_state: tuple[sessionmaker[Session], PaymentInvoice, datetime],
) -> None:
    factory, invoice, now = reconciliation_state
    summary = await reconcile_known_payments(
        factory,
        provider=EvidenceProvider(ChainVerificationUnavailableError("offline")),
        now=now,
    )

    assert summary.attempted == 1
    assert summary.provider_unavailable == 1
    with factory() as session:
        refreshed = session.get(PaymentInvoice, invoice.id)
        assert refreshed is not None and refreshed.status == "expired"


async def test_reconciliation_batch_is_bounded(
    reconciliation_state: tuple[sessionmaker[Session], PaymentInvoice, datetime],
) -> None:
    factory, _, now = reconciliation_state
    with pytest.raises(ValueError):
        await reconcile_known_payments(
            factory,
            provider=EvidenceProvider(_evidence()),
            now=now,
            batch_size=0,
        )
