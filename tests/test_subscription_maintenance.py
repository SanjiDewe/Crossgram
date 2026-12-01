import asyncio
from datetime import UTC, datetime, timedelta

import pytest
from sqlalchemy import create_engine, select
from sqlalchemy.exc import OperationalError
from sqlalchemy.orm import Session, sessionmaker
from sqlalchemy.pool import StaticPool

from sanovabase.db.base import Base
from sanovabase.db.models import PaidEntitlement, Subscription, User
from sanovabase.subscription import maintenance as maintenance_module
from sanovabase.subscription.maintenance import (
    run_subscription_maintenance,
    run_subscription_maintenance_loop,
)
from sanovabase.subscription.subscription_service import activate_verified_purchase


@pytest.fixture
def maintenance_context() -> tuple[sessionmaker[Session], User, datetime]:
    engine = create_engine(
        "sqlite+pysqlite:///:memory:",
        connect_args={"check_same_thread": False},
        poolclass=StaticPool,
    )
    Base.metadata.create_all(engine)
    factory = sessionmaker(engine, expire_on_commit=False)
    now = datetime.now(UTC)
    with factory.begin() as session:
        user = User(
            oidc_subject="subscription-maintenance-user",
            telegram_user_id=778899,
            created_at=now,
        )
        session.add(user)
        session.flush()
    return factory, user, now


def test_maintenance_expires_activates_and_promotes_paid_capacity_fifo(
    maintenance_context: tuple[sessionmaker[Session], User, datetime],
) -> None:
    factory, user, started_at = maintenance_context
    with factory.begin() as session:
        for index in range(1, 5):
            activate_verified_purchase(
                session,
                user_id=user.id,
                plan_code="sanovabase_7d",
                activation_reference=f"maintenance-purchase-{index}",
                now=started_at,
            )
        session.add(
            PaidEntitlement(
                user_id=user.id,
                plan_code="sanovabase_14d",
                activation_reference="maintenance-paid-waiting",
                status="waiting_capacity",
                paid_at=started_at + timedelta(seconds=1),
                promoted_at=None,
                promoted_subscription_id=None,
            )
        )

    run_at = started_at + timedelta(hours=168, seconds=1)
    summary = run_subscription_maintenance(factory, now=run_at)

    assert summary.candidates == 1
    assert summary.processed == 1
    assert summary.failed == 0
    assert summary.expired == 1
    assert summary.activated == 1
    assert summary.paid_entitlements_promoted == 1
    with factory() as session:
        subscriptions = list(
            session.scalars(
                select(Subscription)
                .where(Subscription.user_id == user.id)
                .order_by(Subscription.created_at, Subscription.id)
            )
        )
        active = [item for item in subscriptions if item.status == "active"]
        queued = sorted(
            (item for item in subscriptions if item.status == "queued"),
            key=lambda item: item.queue_position or 0,
        )
        entitlement = session.scalar(select(PaidEntitlement))
        assert len(active) == 1
        assert active[0].activation_reference == "maintenance-purchase-2"
        assert [item.queue_position for item in queued] == [1, 2, 3]
        assert queued[-1].activation_reference == "maintenance-paid-waiting"
        assert entitlement is not None and entitlement.status == "promoted"
        assert entitlement.promoted_subscription_id == queued[-1].id


def test_maintenance_promotes_waiting_entitlements_when_no_active_plan_exists(
    maintenance_context: tuple[sessionmaker[Session], User, datetime],
) -> None:
    factory, user, now = maintenance_context
    with factory.begin() as session:
        session.add_all(
            [
                PaidEntitlement(
                    user_id=user.id,
                    plan_code="sanovabase_7d",
                    activation_reference="waiting-first",
                    status="waiting_capacity",
                    paid_at=now,
                    promoted_at=None,
                    promoted_subscription_id=None,
                ),
                PaidEntitlement(
                    user_id=user.id,
                    plan_code="sanovabase_14d",
                    activation_reference="waiting-second",
                    status="waiting_capacity",
                    paid_at=now + timedelta(seconds=1),
                    promoted_at=None,
                    promoted_subscription_id=None,
                ),
            ]
        )

    summary = run_subscription_maintenance(factory, now=now + timedelta(seconds=2))

    assert summary.activated == 1
    assert summary.paid_entitlements_promoted == 2
    with factory() as session:
        subscriptions = list(
            session.scalars(
                select(Subscription)
                .where(Subscription.user_id == user.id)
                .order_by(Subscription.queue_position)
            )
        )
        assert [(item.status, item.activation_reference) for item in subscriptions] == [
            ("active", "waiting-first"),
            ("queued", "waiting-second"),
        ]


def test_full_capacity_is_not_selected_until_a_slot_is_due(
    maintenance_context: tuple[sessionmaker[Session], User, datetime],
) -> None:
    factory, user, now = maintenance_context
    with factory.begin() as session:
        for index in range(1, 5):
            activate_verified_purchase(
                session,
                user_id=user.id,
                plan_code="sanovabase_7d",
                activation_reference=f"full-capacity-{index}",
                now=now,
            )
        session.add(
            PaidEntitlement(
                user_id=user.id,
                plan_code="sanovabase_7d",
                activation_reference="still-waiting",
                status="waiting_capacity",
                paid_at=now,
                promoted_at=None,
                promoted_subscription_id=None,
            )
        )

    summary = run_subscription_maintenance(factory, now=now + timedelta(minutes=1))

    assert summary.candidates == 0
    assert summary.paid_entitlements_promoted == 0


def test_invalid_candidate_is_rolled_back_and_reported_without_stopping_batch(
    maintenance_context: tuple[sessionmaker[Session], User, datetime],
) -> None:
    factory, user, now = maintenance_context
    with factory.begin() as session:
        session.add(
            PaidEntitlement(
                user_id=user.id,
                plan_code="invalid-plan",
                activation_reference="invalid-waiting-plan",
                status="waiting_capacity",
                paid_at=now,
                promoted_at=None,
                promoted_subscription_id=None,
            )
        )

    summary = run_subscription_maintenance(factory, now=now)

    assert summary.candidates == 1
    assert summary.processed == 0
    assert summary.failed == 1
    with factory() as session:
        entitlement = session.scalar(select(PaidEntitlement))
        assert entitlement is not None and entitlement.status == "waiting_capacity"


async def test_periodic_loop_runs_immediately_and_stops_on_cancellation(
    maintenance_context: tuple[sessionmaker[Session], User, datetime],
) -> None:
    factory, user, now = maintenance_context
    with factory.begin() as session:
        session.add(
            PaidEntitlement(
                user_id=user.id,
                plan_code="sanovabase_7d",
                activation_reference="periodic-waiting",
                status="waiting_capacity",
                paid_at=now,
                promoted_at=None,
                promoted_subscription_id=None,
            )
        )
    task = asyncio.create_task(
        run_subscription_maintenance_loop(
            factory,
            interval_seconds=5,
            clock=lambda: now,
        )
    )
    try:
        for _ in range(100):
            with factory() as session:
                entitlement = session.scalar(select(PaidEntitlement))
                if entitlement is not None and entitlement.status == "promoted":
                    break
            await asyncio.sleep(0.01)
        else:
            pytest.fail("maintenance loop did not promote the entitlement")
    finally:
        task.cancel()
        with pytest.raises(asyncio.CancelledError):
            await task


async def test_periodic_loop_retries_after_database_failure(
    maintenance_context: tuple[sessionmaker[Session], User, datetime],
    monkeypatch: pytest.MonkeyPatch,
) -> None:
    factory, _, now = maintenance_context

    def fail_maintenance(*args: object, **kwargs: object) -> None:
        raise OperationalError("maintenance query failed", {}, RuntimeError("database down"))

    async def stop_after_retry_delay(_: float) -> None:
        raise asyncio.CancelledError

    monkeypatch.setattr(
        maintenance_module,
        "run_subscription_maintenance",
        fail_maintenance,
    )
    with pytest.raises(asyncio.CancelledError):
        await run_subscription_maintenance_loop(
            factory,
            interval_seconds=5,
            clock=lambda: now,
            sleeper=stop_after_retry_delay,
        )


@pytest.mark.parametrize("batch_size", [0, 501])
def test_maintenance_rejects_unbounded_batch_sizes(
    maintenance_context: tuple[sessionmaker[Session], User, datetime],
    batch_size: int,
) -> None:
    factory, _, now = maintenance_context
    with pytest.raises(ValueError, match="between 1 and 500"):
        run_subscription_maintenance(factory, now=now, batch_size=batch_size)
