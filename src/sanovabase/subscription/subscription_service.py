"""Atomic subscription entitlement, activation, and queue lifecycle."""

from datetime import UTC, datetime
from uuid import UUID

from sqlalchemy import select
from sqlalchemy.orm import Session

from sanovabase.db.models import PaidEntitlement, QuotaBalance, Subscription, User
from sanovabase.subscription.plan_catalog import get_plan


class ActiveSubscriptionNotFoundError(LookupError):
    pass


class SubscriptionQueueFullError(RuntimeError):
    pass


class ActivationReferenceConflictError(RuntimeError):
    pass


class SubscriptionUserNotFoundError(LookupError):
    pass


def activate_verified_purchase(
    session: Session,
    *,
    user_id: UUID,
    plan_code: str,
    activation_reference: str,
    now: datetime,
) -> Subscription:
    """Activate or queue one externally verified, idempotent purchase."""

    reference = activation_reference.strip()
    if not reference or len(reference) > 128:
        raise ValueError("activation reference must contain 1-128 characters")
    plan = get_plan(plan_code)
    user = session.get(User, user_id, with_for_update=True)
    if user is None:
        raise SubscriptionUserNotFoundError(str(user_id))

    existing = session.scalar(
        select(Subscription).where(Subscription.activation_reference == reference)
    )
    if existing is not None:
        if existing.user_id != user_id or existing.plan_code != plan.code:
            raise ActivationReferenceConflictError(reference)
        return existing

    advance_subscription_lifecycle(session, user_id=user_id, now=now, lock_user=False)
    promoted = session.scalar(
        select(Subscription).where(Subscription.activation_reference == reference)
    )
    if promoted is not None:
        if promoted.user_id != user_id or promoted.plan_code != plan.code:
            raise ActivationReferenceConflictError(reference)
        return promoted
    active = session.scalar(
        select(Subscription).where(
            Subscription.user_id == user_id,
            Subscription.status == "active",
        )
    )
    queued = list(
        session.scalars(
            select(Subscription)
            .where(
                Subscription.user_id == user_id,
                Subscription.status == "queued",
            )
            .order_by(Subscription.queue_position)
        )
    )
    if active is not None and len(queued) >= 3:
        raise SubscriptionQueueFullError(str(user_id))

    if active is None:
        starts_at = now
        status = "active"
        queue_position = None
    else:
        starts_at = queued[-1].ends_at if queued else active.ends_at
        status = "queued"
        queue_position = len(queued) + 1
    return _create_subscription(
        session,
        user_id=user_id,
        plan_code=plan.code,
        activation_reference=reference,
        status=status,
        starts_at=starts_at,
        queue_position=queue_position,
        now=now,
    )


def activate_or_wait_verified_purchase(
    session: Session,
    *,
    user_id: UUID,
    plan_code: str,
    activation_reference: str,
    now: datetime,
) -> Subscription | PaidEntitlement:
    """Activate/queue, or preserve a paid entitlement when capacity is full."""

    try:
        return activate_verified_purchase(
            session,
            user_id=user_id,
            plan_code=plan_code,
            activation_reference=activation_reference,
            now=now,
        )
    except SubscriptionQueueFullError:
        pass
    reference = activation_reference.strip()
    plan = get_plan(plan_code)
    existing_subscription = session.scalar(
        select(Subscription).where(Subscription.activation_reference == reference)
    )
    if existing_subscription is not None:
        if existing_subscription.user_id != user_id or existing_subscription.plan_code != plan.code:
            raise ActivationReferenceConflictError(reference)
        return existing_subscription
    existing = session.scalar(
        select(PaidEntitlement).where(PaidEntitlement.activation_reference == reference)
    )
    if existing is not None:
        if existing.user_id != user_id or existing.plan_code != plan.code:
            raise ActivationReferenceConflictError(reference)
        return existing
    entitlement = PaidEntitlement(
        user_id=user_id,
        plan_code=plan.code,
        activation_reference=reference,
        status="waiting_capacity",
        paid_at=now,
        promoted_at=None,
        promoted_subscription_id=None,
    )
    session.add(entitlement)
    session.flush()
    return entitlement


def advance_subscription_lifecycle(
    session: Session,
    *,
    user_id: UUID,
    now: datetime,
    lock_user: bool = True,
) -> Subscription | None:
    """Expire an elapsed plan and activate the first paid queued plan."""

    if lock_user:
        user = session.get(User, user_id, with_for_update=True)
        if user is None:
            raise SubscriptionUserNotFoundError(str(user_id))
    subscriptions = list(
        session.scalars(
            select(Subscription)
            .where(
                Subscription.user_id == user_id,
                Subscription.status.in_(("active", "queued")),
            )
            .order_by(Subscription.queue_position)
            .with_for_update()
        )
    )
    active = next((item for item in subscriptions if item.status == "active"), None)
    queued = sorted(
        (item for item in subscriptions if item.status == "queued"),
        key=lambda item: item.queue_position or 0,
    )
    if active is not None and _as_utc(active.ends_at) <= _as_utc(now):
        active.status = "expired"
        active = None
        session.flush()
    if active is None and queued:
        active = queued.pop(0)
        plan = get_plan(active.plan_code)
        active.status = "active"
        active.queue_position = None
        active.starts_at = now
        active.ends_at = now + plan.duration
        session.flush()

    if any(
        subscription.queue_position != position
        for position, subscription in enumerate(queued, start=1)
    ):
        # Unique queue slots cannot be shifted safely in one UPDATE batch: a
        # database may write slot 3 -> 2 before slot 2 -> 1. NULL releases every
        # old slot inside this locked transaction before final positions are set.
        for subscription in queued:
            subscription.queue_position = None
        session.flush()

    projected_start = active.ends_at if active is not None else now
    for position, subscription in enumerate(queued, start=1):
        plan = get_plan(subscription.plan_code)
        subscription.queue_position = position
        subscription.starts_at = projected_start
        subscription.ends_at = projected_start + plan.duration
        projected_start = subscription.ends_at
    session.flush()
    active = _promote_waiting_entitlements(
        session,
        user_id=user_id,
        active=active,
        queued=queued,
        now=now,
    )
    return active


def _promote_waiting_entitlements(
    session: Session,
    *,
    user_id: UUID,
    active: Subscription | None,
    queued: list[Subscription],
    now: datetime,
) -> Subscription | None:
    waiting = list(
        session.scalars(
            select(PaidEntitlement)
            .where(
                PaidEntitlement.user_id == user_id,
                PaidEntitlement.status == "waiting_capacity",
            )
            .order_by(PaidEntitlement.paid_at, PaidEntitlement.id)
            .with_for_update()
        )
    )
    for entitlement in waiting:
        if active is not None and len(queued) >= 3:
            break
        if active is None:
            starts_at = now
            status = "active"
            queue_position = None
        else:
            starts_at = queued[-1].ends_at if queued else active.ends_at
            status = "queued"
            queue_position = len(queued) + 1
        subscription = _create_subscription(
            session,
            user_id=user_id,
            plan_code=entitlement.plan_code,
            activation_reference=entitlement.activation_reference,
            status=status,
            starts_at=starts_at,
            queue_position=queue_position,
            now=now,
        )
        entitlement.status = "promoted"
        entitlement.promoted_at = now
        entitlement.promoted_subscription_id = subscription.id
        if active is None:
            active = subscription
        else:
            queued.append(subscription)
        session.flush()
    return active


def _create_subscription(
    session: Session,
    *,
    user_id: UUID,
    plan_code: str,
    activation_reference: str,
    status: str,
    starts_at: datetime,
    queue_position: int | None,
    now: datetime,
) -> Subscription:
    plan = get_plan(plan_code)
    subscription = Subscription(
        user_id=user_id,
        plan_code=plan.code,
        activation_reference=activation_reference,
        status=status,
        starts_at=starts_at,
        ends_at=starts_at + plan.duration,
        queue_position=queue_position,
        created_at=now,
    )
    session.add(subscription)
    session.flush()
    session.add_all(
        [
            QuotaBalance(
                subscription_id=subscription.id,
                kind="text_characters",
                limit_units=plan.text_characters,
                consumed_units=0,
                reserved_units=0,
                updated_at=now,
            ),
            QuotaBalance(
                subscription_id=subscription.id,
                kind="stt_seconds",
                limit_units=plan.stt_seconds,
                consumed_units=0,
                reserved_units=0,
                updated_at=now,
            ),
        ]
    )
    return subscription


def _as_utc(value: datetime) -> datetime:
    """Normalize SQLite's timezone-naive round trips for UTC comparisons."""

    if value.tzinfo is None:
        return value.replace(tzinfo=UTC)
    return value.astimezone(UTC)


def get_active_subscription(
    session: Session,
    *,
    user_id: UUID,
    now: datetime,
) -> Subscription:
    advance_subscription_lifecycle(session, user_id=user_id, now=now)
    subscription = session.scalar(
        select(Subscription)
        .where(
            Subscription.user_id == user_id,
            Subscription.status == "active",
            Subscription.starts_at <= now,
            Subscription.ends_at > now,
        )
        .with_for_update()
    )
    if subscription is None:
        raise ActiveSubscriptionNotFoundError(str(user_id))
    return subscription
