"""Periodic subscription expiry and paid-capacity promotion maintenance."""

import asyncio
import logging
from collections.abc import Awaitable, Callable
from dataclasses import dataclass
from datetime import UTC, datetime
from uuid import UUID

from sqlalchemy import and_, exists, func, not_, or_, select
from sqlalchemy.exc import SQLAlchemyError
from sqlalchemy.orm import Session, sessionmaker

from sanovabase.db.models import PaidEntitlement, Subscription, User
from sanovabase.subscription.plan_catalog import UnknownPlanError
from sanovabase.subscription.subscription_service import (
    SubscriptionUserNotFoundError,
    advance_subscription_lifecycle,
)

logger = logging.getLogger(__name__)


@dataclass(frozen=True, slots=True)
class SubscriptionMaintenanceSummary:
    candidates: int
    processed: int
    failed: int
    expired: int
    activated: int
    paid_entitlements_promoted: int


def run_subscription_maintenance(
    session_factory: sessionmaker[Session],
    *,
    now: datetime,
    batch_size: int = 100,
) -> SubscriptionMaintenanceSummary:
    """Advance due users in isolated transactions and return metadata-only counts."""

    if not 1 <= batch_size <= 500:
        raise ValueError("batch size must be between 1 and 500")
    candidate_ids = _candidate_user_ids(
        session_factory,
        now=now,
        batch_size=batch_size,
    )
    expired = 0
    activated = 0
    promoted = 0
    failed = 0
    for user_id in candidate_ids:
        try:
            with session_factory.begin() as session:
                before_active_id = session.scalar(
                    select(Subscription.id).where(
                        Subscription.user_id == user_id,
                        Subscription.status == "active",
                    )
                )
                before_expired = _subscription_count(session, user_id, status="expired")
                before_promoted = _entitlement_count(session, user_id, status="promoted")
                advance_subscription_lifecycle(
                    session,
                    user_id=user_id,
                    now=now,
                )
                after_active_id = session.scalar(
                    select(Subscription.id).where(
                        Subscription.user_id == user_id,
                        Subscription.status == "active",
                    )
                )
                expired += _subscription_count(session, user_id, status="expired") - before_expired
                promoted += (
                    _entitlement_count(session, user_id, status="promoted") - before_promoted
                )
                if after_active_id is not None and after_active_id != before_active_id:
                    activated += 1
        except (
            SQLAlchemyError,
            SubscriptionUserNotFoundError,
            UnknownPlanError,
            ValueError,
        ) as error:
            failed += 1
            logger.error(
                "subscription maintenance candidate failed",
                extra={"error_type": type(error).__name__},
            )
    return SubscriptionMaintenanceSummary(
        candidates=len(candidate_ids),
        processed=len(candidate_ids) - failed,
        failed=failed,
        expired=expired,
        activated=activated,
        paid_entitlements_promoted=promoted,
    )


async def run_subscription_maintenance_loop(
    session_factory: sessionmaker[Session],
    *,
    interval_seconds: int,
    batch_size: int = 100,
    clock: Callable[[], datetime] = lambda: datetime.now(UTC),
    sleeper: Callable[[float], Awaitable[None]] = asyncio.sleep,
) -> None:
    """Run maintenance until task cancellation; never retain user content."""

    if not 5 <= interval_seconds <= 3600:
        raise ValueError("maintenance interval must be between 5 and 3600 seconds")
    while True:
        try:
            summary = await asyncio.to_thread(
                run_subscription_maintenance,
                session_factory,
                now=clock(),
                batch_size=batch_size,
            )
        except SQLAlchemyError as error:
            logger.error(
                "subscription maintenance database attempt failed",
                extra={"error_type": type(error).__name__},
            )
            await sleeper(interval_seconds)
            continue
        if (
            summary.failed
            or summary.expired
            or summary.activated
            or summary.paid_entitlements_promoted
        ):
            logger.info(
                "subscription maintenance completed",
                extra={
                    "processed": summary.processed,
                    "failed": summary.failed,
                    "expired": summary.expired,
                    "activated": summary.activated,
                    "paid_entitlements_promoted": summary.paid_entitlements_promoted,
                },
            )
        await sleeper(interval_seconds)


def _candidate_user_ids(
    session_factory: sessionmaker[Session],
    *,
    now: datetime,
    batch_size: int,
) -> list[UUID]:
    active = exists(
        select(Subscription.id).where(
            Subscription.user_id == User.id,
            Subscription.status == "active",
        )
    )
    active_due = exists(
        select(Subscription.id).where(
            Subscription.user_id == User.id,
            Subscription.status == "active",
            Subscription.ends_at <= now,
        )
    )
    queued = exists(
        select(Subscription.id).where(
            Subscription.user_id == User.id,
            Subscription.status == "queued",
        )
    )
    waiting = exists(
        select(PaidEntitlement.id).where(
            PaidEntitlement.user_id == User.id,
            PaidEntitlement.status == "waiting_capacity",
        )
    )
    queued_count = (
        select(func.count())
        .select_from(Subscription)
        .where(
            Subscription.user_id == User.id,
            Subscription.status == "queued",
        )
        .correlate(User)
        .scalar_subquery()
    )
    with session_factory() as session:
        return list(
            session.scalars(
                select(User.id)
                .where(
                    or_(
                        active_due,
                        and_(not_(active), queued),
                        and_(waiting, or_(not_(active), queued_count < 3)),
                    )
                )
                .order_by(User.id)
                .limit(batch_size)
            )
        )


def _subscription_count(session: Session, user_id: UUID, *, status: str) -> int:
    return (
        session.scalar(
            select(func.count())
            .select_from(Subscription)
            .where(Subscription.user_id == user_id, Subscription.status == status)
        )
        or 0
    )


def _entitlement_count(session: Session, user_id: UUID, *, status: str) -> int:
    return (
        session.scalar(
            select(func.count())
            .select_from(PaidEntitlement)
            .where(PaidEntitlement.user_id == user_id, PaidEntitlement.status == status)
        )
        or 0
    )
