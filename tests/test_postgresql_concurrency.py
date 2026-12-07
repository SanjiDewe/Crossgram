import os
from collections.abc import Iterator
from concurrent.futures import ThreadPoolExecutor
from datetime import UTC, datetime, timedelta
from decimal import Decimal
from threading import Barrier
from types import SimpleNamespace
from typing import cast
from uuid import UUID, uuid4

import pytest
from sqlalchemy import Engine, create_engine, func, select
from sqlalchemy.engine import make_url
from sqlalchemy.exc import IntegrityError, OperationalError
from sqlalchemy.orm import Session, sessionmaker

from sanovabase.admin.admin_service import AdminPrincipal
from sanovabase.api.admin_bot_routes import _claim_reply_retry
from sanovabase.api.auth_runtime import AuthRuntime
from sanovabase.core.config import Settings
from sanovabase.db.base import Base
from sanovabase.db.models import (
    AdminBotUpdate,
    DeviceBinding,
    OidcLoginAttempt,
    PaidEntitlement,
    PaymentInvoice,
    PaymentTransaction,
    PaymentVerification,
    QuotaBalance,
    Subscription,
    TrialDailyRequestUsage,
    UsageReservation,
    User,
)
from sanovabase.identity.oidc_login import LoginAttemptRateLimitError, issue_login_attempt
from sanovabase.payment.contracts import ChainVerificationEvidence, PaymentDecision
from sanovabase.payment.payment_service import expire_due_invoices, record_payment_verification
from sanovabase.subscription import maintenance as maintenance_module
from sanovabase.subscription.free_trial_service import resolve_ai_entitlement
from sanovabase.subscription.maintenance import run_subscription_maintenance
from sanovabase.subscription.quota_service import (
    InsufficientQuotaError,
    TrialDailyRequestLimitExceededError,
    reserve_quota,
)

TEST_CONTRACT = "0x-test-contract"


@pytest.fixture(scope="module")
def postgres_engine() -> Iterator[Engine]:
    if os.getenv("SANOVABASE_RUN_POSTGRES_TESTS") != "1":
        pytest.skip("set SANOVABASE_RUN_POSTGRES_TESTS=1 for PostgreSQL integration tests")
    database_url = Settings().database_url
    if not database_url or make_url(database_url).get_backend_name() != "postgresql":
        pytest.skip("a PostgreSQL SANOVABASE_DATABASE_URL is required")

    schema = f"sanovabase_test_{uuid4().hex}"
    administration_engine = create_engine(
        database_url,
        pool_pre_ping=True,
        connect_args={"connect_timeout": 5},
    )
    try:
        with administration_engine.begin() as connection:
            connection.exec_driver_sql(f'CREATE SCHEMA "{schema}"')
    except OperationalError:
        administration_engine.dispose()
        raise RuntimeError("PostgreSQL integration database is unavailable") from None
    engine = create_engine(
        database_url,
        connect_args={
            "connect_timeout": 5,
            "options": f"-csearch_path={schema}",
        },
        pool_pre_ping=True,
    )
    try:
        Base.metadata.create_all(engine)
        yield engine
    finally:
        engine.dispose()
        with administration_engine.begin() as connection:
            connection.exec_driver_sql(f'DROP SCHEMA "{schema}" CASCADE')
        administration_engine.dispose()


def _factory(engine: Engine) -> sessionmaker[Session]:
    return sessionmaker(engine, expire_on_commit=False)


def _create_user(factory: sessionmaker[Session], *, suffix: str) -> UUID:
    with factory.begin() as session:
        user = User(
            oidc_subject=f"postgres-{suffix}-{uuid4()}",
            telegram_user_id=uuid4().int % 9_000_000_000 + 1_000_000_000,
            created_at=datetime.now(UTC),
        )
        session.add(user)
        session.flush()
        return user.id


def test_concurrent_login_attempts_respect_global_limit(postgres_engine: Engine) -> None:
    factory = _factory(postgres_engine)
    barrier = Barrier(2)
    now = datetime.now(UTC)

    def issue(_: int) -> str:
        barrier.wait(timeout=5)
        try:
            with factory.begin() as session:
                issue_login_attempt(
                    session,
                    client_id="123456789",
                    redirect_uri="sanovabase://auth/callback",
                    code_challenge="a" * 43,
                    now=now,
                    max_per_minute=1,
                )
        except LoginAttemptRateLimitError:
            return "limited"
        return "issued"

    with ThreadPoolExecutor(max_workers=2) as executor:
        outcomes = list(executor.map(issue, (1, 2)))

    assert sorted(outcomes) == ["issued", "limited"]
    with factory() as session:
        assert session.scalar(select(func.count()).select_from(OidcLoginAttempt)) == 1


def test_concurrent_reply_retries_claim_once(postgres_engine: Engine) -> None:
    factory = _factory(postgres_engine)
    runtime = cast(AuthRuntime, SimpleNamespace(session_factory=factory))
    principal = AdminPrincipal(telegram_user_id=1_122_334_455)
    now = datetime.now(UTC)
    with factory.begin() as session:
        session.add(
            AdminBotUpdate(
                update_id=1_000_001,
                actor_telegram_user_id=principal.telegram_user_id,
                command_name="/case_new",
                status="delivery_failed",
                received_at=now,
                finalized_at=now,
            )
        )
    barrier = Barrier(2)

    def claim(_: int) -> str | None:
        barrier.wait(timeout=5)
        return _claim_reply_retry(runtime, update_id=1_000_001, principal=principal, now=now)

    with ThreadPoolExecutor(max_workers=2) as executor:
        outcomes = list(executor.map(claim, (1, 2)))
    assert sorted(outcomes, key=lambda value: value or "") == [None, "/case_new"]


def _create_pending_invoice(
    factory: sessionmaker[Session],
    *,
    user_id: UUID,
    created_at: datetime,
) -> UUID:
    with factory.begin() as session:
        invoice = PaymentInvoice(
            user_id=user_id,
            subscription_id=None,
            paid_entitlement_id=None,
            plan_code="sanovabase_7d",
            status="pending",
            completion_mode=None,
            network="test-network",
            asset="USDC",
            token_contract=TEST_CONTRACT,
            recipient_address="0x-test-recipient",
            fiat_currency="USD",
            fiat_amount=Decimal("10.00000000"),
            quoted_asset_per_fiat=Decimal("0.800000000000000000"),
            expected_received_amount=Decimal("8.000000000000000000"),
            network_fee_amount=Decimal("0.100000000000000000"),
            transfer_amount=Decimal("8.100000000000000000"),
            price_source="postgres-concurrency-test",
            price_observed_at=created_at,
            created_at=created_at,
            expires_at=created_at + timedelta(minutes=30),
            completed_at=None,
        )
        session.add(invoice)
        session.flush()
        return invoice.id


def test_partial_unique_index_allows_only_one_concurrent_active_device(
    postgres_engine: Engine,
) -> None:
    factory = _factory(postgres_engine)
    user_id = _create_user(factory, suffix="device")
    barrier = Barrier(2)

    def insert_device(sequence: int) -> str:
        with factory() as session:
            session.add(
                DeviceBinding(
                    user_id=user_id,
                    public_key_thumbprint=f"postgres-device-{uuid4()}",
                    public_key=bytes([sequence]) * 32,
                    created_at=datetime.now(UTC),
                    revoked_at=None,
                )
            )
            barrier.wait(timeout=5)
            try:
                session.commit()
            except IntegrityError:
                session.rollback()
                return "rejected"
            return "committed"

    with ThreadPoolExecutor(max_workers=2) as executor:
        outcomes = list(executor.map(insert_device, (1, 2)))

    assert sorted(outcomes) == ["committed", "rejected"]
    with factory() as session:
        active_count = session.scalar(
            select(func.count())
            .select_from(DeviceBinding)
            .where(DeviceBinding.user_id == user_id, DeviceBinding.revoked_at.is_(None))
        )
    assert active_count == 1


def test_row_lock_prevents_concurrent_quota_over_reservation(
    postgres_engine: Engine,
) -> None:
    factory = _factory(postgres_engine)
    user_id = _create_user(factory, suffix="quota")
    now = datetime.now(UTC)
    with factory.begin() as session:
        subscription = Subscription(
            user_id=user_id,
            plan_code="postgres-concurrency",
            status="active",
            starts_at=now,
            ends_at=now + timedelta(days=7),
            queue_position=None,
            created_at=now,
        )
        session.add(subscription)
        session.flush()
        subscription_id = subscription.id
        session.add(
            QuotaBalance(
                subscription_id=subscription_id,
                kind="text_characters",
                limit_units=10,
                consumed_units=0,
                reserved_units=0,
                updated_at=now,
            )
        )

    barrier = Barrier(2)

    def reserve(sequence: int) -> str:
        with factory() as session:
            barrier.wait(timeout=5)
            try:
                reserve_quota(
                    session,
                    request_key=f"postgres-concurrent-{sequence}-{uuid4()}",
                    subscription_id=subscription_id,
                    kind="text_characters",
                    units=8,
                    now=datetime.now(UTC),
                )
                session.commit()
            except InsufficientQuotaError:
                session.rollback()
                return "insufficient"
            return "reserved"

    with ThreadPoolExecutor(max_workers=2) as executor:
        outcomes = list(executor.map(reserve, (1, 2)))

    assert sorted(outcomes) == ["insufficient", "reserved"]
    with factory() as session:
        balance = session.scalar(
            select(QuotaBalance).where(
                QuotaBalance.subscription_id == subscription_id,
                QuotaBalance.kind == "text_characters",
            )
        )
        reservation_count = session.scalar(
            select(func.count())
            .select_from(UsageReservation)
            .where(UsageReservation.subscription_id == subscription_id)
        )
    assert balance is not None
    assert balance.reserved_units == 8
    assert reservation_count == 1


def test_concurrent_free_trial_requests_respect_daily_cap(postgres_engine: Engine) -> None:
    factory = _factory(postgres_engine)
    user_id = _create_user(factory, suffix="trial-daily")
    now = datetime.now(UTC)
    with factory.begin() as session:
        trial = resolve_ai_entitlement(
            session,
            user_id=user_id,
            request_kind="text",
            request_units=1,
            now=now,
        )
        trial_id = trial.id

    def reserve(sequence: int) -> str:
        with factory.begin() as session:
            try:
                reserve_quota(
                    session,
                    request_key=f"trial-daily-{uuid4()}-{sequence}",
                    subscription_id=trial_id,
                    kind="text_characters",
                    units=1,
                    now=now,
                    daily_request_kind="text",
                )
            except TrialDailyRequestLimitExceededError:
                return "limited"
        return "reserved"

    with ThreadPoolExecutor(max_workers=8) as executor:
        outcomes = list(executor.map(reserve, range(20)))

    assert outcomes.count("reserved") == 15
    assert outcomes.count("limited") == 5
    with factory() as session:
        counter = session.scalar(
            select(TrialDailyRequestUsage).where(
                TrialDailyRequestUsage.subscription_id == trial_id,
                TrialDailyRequestUsage.usage_date == now.date(),
                TrialDailyRequestUsage.kind == "text",
            )
        )
    assert counter is not None and counter.request_count == 15


def test_concurrent_first_requests_create_one_free_trial(postgres_engine: Engine) -> None:
    factory = _factory(postgres_engine)
    user_id = _create_user(factory, suffix="trial-enrollment")
    now = datetime.now(UTC)
    barrier = Barrier(8)

    def start_trial(_: int) -> UUID:
        barrier.wait(timeout=5)
        with factory.begin() as session:
            trial = resolve_ai_entitlement(
                session,
                user_id=user_id,
                request_kind="text",
                request_units=1,
                now=now,
            )
            return trial.id

    with ThreadPoolExecutor(max_workers=8) as executor:
        trial_ids = list(executor.map(start_trial, range(8)))

    assert len(set(trial_ids)) == 1
    with factory() as session:
        count = session.scalar(
            select(func.count())
            .select_from(Subscription)
            .where(
                Subscription.user_id == user_id,
                Subscription.plan_code == "sanovabase_free_trial",
            )
        )
    assert count == 1


def test_concurrent_maintenance_promotes_paid_entitlement_once(
    postgres_engine: Engine,
    monkeypatch: pytest.MonkeyPatch,
) -> None:
    factory = _factory(postgres_engine)
    user_id = _create_user(factory, suffix="promotion")
    now = datetime.now(UTC)
    activation_reference = f"postgres-paid-entitlement-{uuid4()}"
    with factory.begin() as session:
        session.add(
            PaidEntitlement(
                user_id=user_id,
                plan_code="sanovabase_14d",
                activation_reference=activation_reference,
                status="waiting_capacity",
                paid_at=now,
                promoted_at=None,
                promoted_subscription_id=None,
            )
        )

    original_candidate_user_ids = maintenance_module._candidate_user_ids
    candidate_barrier = Barrier(2)

    def synchronized_candidate_user_ids(
        session_factory: sessionmaker[Session],
        *,
        now: datetime,
        batch_size: int,
    ) -> list[UUID]:
        candidate_ids = original_candidate_user_ids(
            session_factory,
            now=now,
            batch_size=batch_size,
        )
        candidate_barrier.wait(timeout=10)
        return candidate_ids

    monkeypatch.setattr(
        maintenance_module,
        "_candidate_user_ids",
        synchronized_candidate_user_ids,
    )

    def run_maintenance() -> maintenance_module.SubscriptionMaintenanceSummary:
        return run_subscription_maintenance(factory, now=now)

    with ThreadPoolExecutor(max_workers=2) as executor:
        summaries = list(executor.map(lambda _: run_maintenance(), range(2)))

    assert all(summary.failed == 0 for summary in summaries)
    with factory() as session:
        entitlement = session.scalar(
            select(PaidEntitlement).where(
                PaidEntitlement.activation_reference == activation_reference
            )
        )
        subscriptions = list(
            session.scalars(
                select(Subscription).where(
                    Subscription.activation_reference == activation_reference
                )
            )
        )

    assert entitlement is not None
    assert entitlement.status == "promoted"
    assert entitlement.promoted_at is not None
    assert entitlement.promoted_subscription_id is not None
    assert len(subscriptions) == 1
    assert subscriptions[0].id == entitlement.promoted_subscription_id
    assert subscriptions[0].status == "active"


def test_concurrent_identical_payment_webhooks_complete_invoice_once(
    postgres_engine: Engine,
) -> None:
    factory = _factory(postgres_engine)
    user_id = _create_user(factory, suffix="payment-idempotency")
    created_at = datetime.now(UTC)
    invoice_id = _create_pending_invoice(factory, user_id=user_id, created_at=created_at)
    evidence = ChainVerificationEvidence(
        trusted_source="postgres-concurrency-test",
        source_reference=f"verification-{uuid4()}",
        provider_status="COMPLETE",
        finality_confirmed=True,
        transaction_hash=f"0x{uuid4().hex}",
        network="test-network",
        asset="USDC",
        token_contract=TEST_CONTRACT,
        recipient_address="0x-test-recipient",
        received_amount=Decimal("8.000000000000000000"),
    )
    barrier = Barrier(2)

    def apply_webhook(_: int) -> PaymentDecision:
        with factory.begin() as session:
            barrier.wait(timeout=10)
            return record_payment_verification(
                session,
                invoice_id=invoice_id,
                evidence=evidence,
                now=created_at + timedelta(minutes=2),
            )

    with ThreadPoolExecutor(max_workers=2) as executor:
        decisions = list(executor.map(apply_webhook, (1, 2)))

    assert decisions[0] == decisions[1]
    with factory() as session:
        invoice = session.get(PaymentInvoice, invoice_id)
        transaction_count = session.scalar(
            select(func.count())
            .select_from(PaymentTransaction)
            .where(PaymentTransaction.transaction_hash == evidence.transaction_hash)
        )
        verification_count = session.scalar(
            select(func.count())
            .select_from(PaymentVerification)
            .where(PaymentVerification.source_reference == evidence.source_reference)
        )
        subscription_count = session.scalar(
            select(func.count())
            .select_from(Subscription)
            .where(Subscription.activation_reference == f"chain:{evidence.transaction_hash}")
        )

    assert invoice is not None
    assert invoice.status == "complete"
    assert invoice.subscription_id is not None
    assert transaction_count == 1
    assert verification_count == 1
    assert subscription_count == 1


def test_concurrent_invoice_expiry_workers_claim_due_invoice_once(
    postgres_engine: Engine,
) -> None:
    factory = _factory(postgres_engine)
    user_id = _create_user(factory, suffix="invoice-expiry")
    now = datetime.now(UTC)
    invoice_id = _create_pending_invoice(
        factory,
        user_id=user_id,
        created_at=now - timedelta(minutes=31),
    )
    barrier = Barrier(2)

    def expire_invoices(_: int) -> list[UUID]:
        with factory.begin() as session:
            barrier.wait(timeout=10)
            return expire_due_invoices(session, now=now)

    with ThreadPoolExecutor(max_workers=2) as executor:
        expired_ids = list(executor.map(expire_invoices, (1, 2)))

    assert sum(invoice_id in batch for batch in expired_ids) == 1
    with factory() as session:
        invoice = session.get(PaymentInvoice, invoice_id)

    assert invoice is not None
    assert invoice.status == "expired"
