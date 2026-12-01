from datetime import UTC, datetime, timedelta
from uuid import uuid4

import pytest
from sqlalchemy import create_engine, select
from sqlalchemy.orm import Session

from sanovabase.db.base import Base
from sanovabase.db.models import PaidEntitlement, QuotaBalance, Subscription, User
from sanovabase.subscription.plan_catalog import PLANS, UnknownPlanError, get_plan
from sanovabase.subscription.subscription_service import (
    ActivationReferenceConflictError,
    SubscriptionQueueFullError,
    activate_or_wait_verified_purchase,
    activate_verified_purchase,
    advance_subscription_lifecycle,
    get_active_subscription,
)


@pytest.fixture
def subscription_state() -> tuple[Session, User, datetime]:
    engine = create_engine("sqlite+pysqlite:///:memory:")
    Base.metadata.create_all(engine)
    session = Session(engine)
    now = datetime.now(UTC)
    user = User(
        oidc_subject=f"subscription-{uuid4()}",
        telegram_user_id=7070,
        created_at=now,
    )
    session.add(user)
    session.commit()
    yield session, user, now
    session.close()


def test_catalog_contains_only_approved_duration_and_quota_entitlements() -> None:
    assert set(PLANS) == {"sanovabase_7d", "sanovabase_14d", "sanovabase_30d"}
    assert [plan.duration.total_seconds() / 3600 for plan in PLANS.values()] == [
        168,
        336,
        720,
    ]
    assert [plan.text_characters for plan in PLANS.values()] == [80_000, 160_000, 320_000]
    assert [plan.stt_seconds for plan in PLANS.values()] == [3_600, 7_200, 14_400]
    assert all(not hasattr(plan, "price") for plan in PLANS.values())
    with pytest.raises(UnknownPlanError):
        get_plan("unapproved-plan")


def test_verified_purchase_activates_with_exact_entitlements(
    subscription_state: tuple[Session, User, datetime],
) -> None:
    session, user, now = subscription_state
    subscription = activate_verified_purchase(
        session,
        user_id=user.id,
        plan_code="sanovabase_7d",
        activation_reference="verified-payment-1",
        now=now,
    )
    session.commit()

    assert subscription.status == "active"
    assert subscription.starts_at.replace(tzinfo=UTC) == now
    assert subscription.ends_at.replace(tzinfo=UTC) == now + timedelta(hours=168)
    balances = {item.kind: item for item in session.scalars(select(QuotaBalance))}
    assert balances["text_characters"].limit_units == 80_000
    assert balances["stt_seconds"].limit_units == 3_600


def test_repeated_activation_reference_is_idempotent(
    subscription_state: tuple[Session, User, datetime],
) -> None:
    session, user, now = subscription_state
    first = activate_verified_purchase(
        session,
        user_id=user.id,
        plan_code="sanovabase_14d",
        activation_reference="verified-payment-repeat",
        now=now,
    )
    session.commit()
    repeated = activate_verified_purchase(
        session,
        user_id=user.id,
        plan_code="sanovabase_14d",
        activation_reference="verified-payment-repeat",
        now=now + timedelta(minutes=1),
    )
    session.commit()

    assert repeated.id == first.id
    assert session.query(Subscription).count() == 1
    assert session.query(QuotaBalance).count() == 2


def test_activation_reference_cannot_be_reused_for_another_plan(
    subscription_state: tuple[Session, User, datetime],
) -> None:
    session, user, now = subscription_state
    activate_verified_purchase(
        session,
        user_id=user.id,
        plan_code="sanovabase_7d",
        activation_reference="verified-payment-conflict",
        now=now,
    )
    session.commit()

    with pytest.raises(ActivationReferenceConflictError):
        activate_verified_purchase(
            session,
            user_id=user.id,
            plan_code="sanovabase_30d",
            activation_reference="verified-payment-conflict",
            now=now,
        )


def test_queue_accepts_three_paid_plans_and_rejects_the_fourth(
    subscription_state: tuple[Session, User, datetime],
) -> None:
    session, user, now = subscription_state
    for number, plan_code in enumerate(
        ["sanovabase_7d", "sanovabase_14d", "sanovabase_30d", "sanovabase_7d"],
        start=1,
    ):
        activate_verified_purchase(
            session,
            user_id=user.id,
            plan_code=plan_code,
            activation_reference=f"verified-payment-{number}",
            now=now,
        )
    session.commit()
    queued = list(
        session.scalars(
            select(Subscription)
            .where(Subscription.status == "queued")
            .order_by(Subscription.queue_position)
        )
    )
    assert [item.queue_position for item in queued] == [1, 2, 3]

    with pytest.raises(SubscriptionQueueFullError):
        activate_verified_purchase(
            session,
            user_id=user.id,
            plan_code="sanovabase_14d",
            activation_reference="verified-payment-5",
            now=now,
        )


def test_expiry_promotes_first_queue_item_and_preserves_full_paid_duration(
    subscription_state: tuple[Session, User, datetime],
) -> None:
    session, user, now = subscription_state
    first = activate_verified_purchase(
        session,
        user_id=user.id,
        plan_code="sanovabase_7d",
        activation_reference="verified-payment-active",
        now=now,
    )
    second = activate_verified_purchase(
        session,
        user_id=user.id,
        plan_code="sanovabase_14d",
        activation_reference="verified-payment-next",
        now=now,
    )
    third = activate_verified_purchase(
        session,
        user_id=user.id,
        plan_code="sanovabase_30d",
        activation_reference="verified-payment-third",
        now=now,
    )
    session.commit()
    delayed_activation = first.ends_at + timedelta(hours=2)

    active = advance_subscription_lifecycle(session, user_id=user.id, now=delayed_activation)
    session.commit()

    assert first.status == "expired"
    assert active is not None and active.id == second.id
    assert second.starts_at == delayed_activation
    assert second.ends_at == delayed_activation + timedelta(hours=336)
    assert third.queue_position == 1
    assert third.starts_at == second.ends_at
    assert third.ends_at == second.ends_at + timedelta(hours=720)


def test_entitlement_lookup_advances_queue_before_authorizing_ai(
    subscription_state: tuple[Session, User, datetime],
) -> None:
    session, user, now = subscription_state
    first = activate_verified_purchase(
        session,
        user_id=user.id,
        plan_code="sanovabase_7d",
        activation_reference="verified-payment-old",
        now=now,
    )
    next_plan = activate_verified_purchase(
        session,
        user_id=user.id,
        plan_code="sanovabase_30d",
        activation_reference="verified-payment-new",
        now=now,
    )
    session.commit()

    active = get_active_subscription(
        session,
        user_id=user.id,
        now=first.ends_at + timedelta(seconds=1),
    )
    session.commit()

    assert active.id == next_plan.id
    assert active.status == "active"


def test_paid_entitlements_wait_outside_queue_and_promote_fifo(
    subscription_state: tuple[Session, User, datetime],
) -> None:
    session, user, now = subscription_state
    subscriptions = []
    for number in range(4):
        subscriptions.append(
            activate_verified_purchase(
                session,
                user_id=user.id,
                plan_code="sanovabase_7d",
                activation_reference=f"capacity-fill-{number}",
                now=now,
            )
        )
    first_waiting = activate_or_wait_verified_purchase(
        session,
        user_id=user.id,
        plan_code="sanovabase_14d",
        activation_reference="paid-waiting-first",
        now=now + timedelta(seconds=1),
    )
    second_waiting = activate_or_wait_verified_purchase(
        session,
        user_id=user.id,
        plan_code="sanovabase_30d",
        activation_reference="paid-waiting-second",
        now=now + timedelta(seconds=2),
    )
    session.commit()

    assert isinstance(first_waiting, PaidEntitlement)
    assert isinstance(second_waiting, PaidEntitlement)
    assert session.query(Subscription).filter_by(status="queued").count() == 3
    assert session.query(PaidEntitlement).filter_by(status="waiting_capacity").count() == 2

    active = subscriptions[0]
    advance_subscription_lifecycle(
        session,
        user_id=user.id,
        now=active.ends_at + timedelta(seconds=1),
    )
    session.commit()

    session.refresh(first_waiting)
    session.refresh(second_waiting)
    assert first_waiting.status == "promoted"
    assert first_waiting.promoted_subscription_id is not None
    assert second_waiting.status == "waiting_capacity"
    queue = list(
        session.scalars(
            select(Subscription)
            .where(Subscription.status == "queued")
            .order_by(Subscription.queue_position)
        )
    )
    assert len(queue) == 3
    assert queue[-1].activation_reference == "paid-waiting-first"
    assert queue[-1].queue_position == 3


def test_waiting_entitlement_promotes_directly_when_no_subscription_exists(
    subscription_state: tuple[Session, User, datetime],
) -> None:
    session, user, now = subscription_state
    waiting = PaidEntitlement(
        user_id=user.id,
        plan_code="sanovabase_30d",
        activation_reference="orphan-paid-waiting",
        status="waiting_capacity",
        paid_at=now,
        promoted_at=None,
        promoted_subscription_id=None,
    )
    session.add(waiting)
    session.commit()

    active = advance_subscription_lifecycle(session, user_id=user.id, now=now)
    session.commit()

    assert active is not None
    assert active.status == "active"
    assert active.activation_reference == waiting.activation_reference
    assert waiting.status == "promoted"
    assert waiting.promoted_subscription_id == active.id
