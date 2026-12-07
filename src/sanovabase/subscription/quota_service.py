"""Idempotent quota reservation and actual-usage settlement."""

from dataclasses import dataclass
from datetime import UTC, datetime
from uuid import UUID

from sqlalchemy import select
from sqlalchemy.orm import Session

from sanovabase.db.models import (
    QuotaBalance,
    Subscription,
    TrialDailyRequestUsage,
    UsageReservation,
    User,
)


class QuotaBalanceNotFoundError(LookupError):
    pass


class InsufficientQuotaError(RuntimeError):
    pass


class ReservationConflictError(RuntimeError):
    pass


class ReservationNotFoundError(LookupError):
    pass


class TrialDailyRequestLimitExceededError(RuntimeError):
    pass


@dataclass(frozen=True, slots=True)
class QuotaReservationDecision:
    reservation: UsageReservation
    created: bool


def reserve_quota(
    session: Session,
    *,
    request_key: str,
    subscription_id: UUID,
    kind: str,
    units: int,
    now: datetime,
    daily_request_kind: str | None = None,
) -> UsageReservation:
    """Reserve quota once for an idempotency key.

    The caller controls commit/rollback. A repeated identical request returns
    the same reservation without incrementing the balance again.
    """

    return reserve_quota_decision(
        session,
        request_key=request_key,
        subscription_id=subscription_id,
        kind=kind,
        units=units,
        now=now,
        daily_request_kind=daily_request_kind,
    ).reservation


def reserve_quota_decision(
    session: Session,
    *,
    request_key: str,
    subscription_id: UUID,
    kind: str,
    units: int,
    now: datetime,
    daily_request_kind: str | None = None,
) -> QuotaReservationDecision:
    """Reserve quota and report whether this caller created the reservation."""

    normalized_key = request_key.strip()
    if not normalized_key:
        raise ValueError("request_key must not be blank")
    if units <= 0:
        raise ValueError("units must be positive")

    existing = session.scalar(
        select(UsageReservation)
        .where(UsageReservation.request_key == normalized_key)
        .with_for_update()
    )
    if existing is not None:
        if (
            existing.subscription_id != subscription_id
            or existing.kind != kind
            or existing.reserved_units != units
        ):
            raise ReservationConflictError("request key was reused with different parameters")
        return QuotaReservationDecision(reservation=existing, created=False)

    if daily_request_kind is not None:
        _reserve_trial_daily_request(
            session,
            subscription_id=subscription_id,
            request_kind=daily_request_kind,
            quota_kind=kind,
            now=now,
        )

    balance = session.scalar(
        select(QuotaBalance)
        .where(
            QuotaBalance.subscription_id == subscription_id,
            QuotaBalance.kind == kind,
        )
        .with_for_update()
    )
    if balance is None:
        raise QuotaBalanceNotFoundError(f"{subscription_id}:{kind}")

    available = balance.limit_units - balance.consumed_units - balance.reserved_units
    if units > available:
        raise InsufficientQuotaError(f"requested {units}, available {available}")

    balance.reserved_units += units
    balance.updated_at = now
    reservation = UsageReservation(
        request_key=normalized_key,
        subscription_id=subscription_id,
        kind=kind,
        reserved_units=units,
        settled_units=None,
        status="active",
        created_at=now,
        finalized_at=None,
    )
    session.add(reservation)
    session.flush()
    return QuotaReservationDecision(reservation=reservation, created=True)


def _reserve_trial_daily_request(
    session: Session,
    *,
    subscription_id: UUID,
    request_kind: str,
    quota_kind: str,
    now: datetime,
) -> None:
    subscription = session.get(Subscription, subscription_id)
    if subscription is None or subscription.plan_code != "sanovabase_free_trial":
        return
    expected_quota_kind = {
        "text": "text_characters",
        "voice": "stt_seconds",
    }.get(request_kind)
    if expected_quota_kind is None or quota_kind != expected_quota_kind:
        raise ValueError("trial daily request kind does not match quota kind")

    user = session.get(User, subscription.user_id, with_for_update=True)
    if user is None:
        raise LookupError(str(subscription.user_id))
    # Keep lock ordering aligned with entitlement resolution: user first, then
    # subscription, daily counter, and quota balance.
    subscription = session.scalar(
        select(Subscription).where(Subscription.id == subscription_id).with_for_update()
    )
    if subscription is None or subscription.plan_code != "sanovabase_free_trial":
        raise LookupError(str(subscription_id))
    usage_date = now.astimezone(UTC).date()
    daily_usage = session.scalar(
        select(TrialDailyRequestUsage)
        .where(
            TrialDailyRequestUsage.subscription_id == subscription_id,
            TrialDailyRequestUsage.usage_date == usage_date,
            TrialDailyRequestUsage.kind == request_kind,
        )
        .with_for_update()
    )
    limit = 15 if request_kind == "text" else 5
    if daily_usage is None:
        session.add(
            TrialDailyRequestUsage(
                subscription_id=subscription_id,
                usage_date=usage_date,
                kind=request_kind,
                request_count=1,
                updated_at=now,
            )
        )
        session.flush()
        return
    if daily_usage.request_count >= limit:
        raise TrialDailyRequestLimitExceededError(request_kind)
    daily_usage.request_count += 1
    daily_usage.updated_at = now
    session.flush()


def settle_quota(
    session: Session,
    *,
    request_key: str,
    actual_units: int,
    now: datetime,
) -> UsageReservation:
    """Settle an active reservation to provider-proven actual usage."""

    if actual_units < 0:
        raise ValueError("actual_units must not be negative")

    reservation = _locked_reservation(session, request_key)
    if reservation.status == "settled":
        if reservation.settled_units != actual_units:
            raise ReservationConflictError("reservation was already settled differently")
        return reservation
    if reservation.status == "released":
        raise ReservationConflictError("released reservation cannot be settled")
    if actual_units > reservation.reserved_units:
        raise ReservationConflictError("actual usage exceeds reserved units")

    balance = _locked_balance(session, reservation)
    balance.reserved_units -= reservation.reserved_units
    balance.consumed_units += actual_units
    balance.updated_at = now
    reservation.settled_units = actual_units
    reservation.status = "settled"
    reservation.finalized_at = now
    session.flush()
    return reservation


def release_quota(
    session: Session,
    *,
    request_key: str,
    now: datetime,
) -> UsageReservation:
    """Release an unbilled reservation after cancellation/provider failure."""

    reservation = _locked_reservation(session, request_key)
    if reservation.status == "released":
        return reservation
    if reservation.status == "settled":
        raise ReservationConflictError("settled reservation cannot be released")

    balance = _locked_balance(session, reservation)
    balance.reserved_units -= reservation.reserved_units
    balance.updated_at = now
    reservation.settled_units = 0
    reservation.status = "released"
    reservation.finalized_at = now
    session.flush()
    return reservation


def _locked_reservation(session: Session, request_key: str) -> UsageReservation:
    reservation = session.scalar(
        select(UsageReservation)
        .where(UsageReservation.request_key == request_key.strip())
        .with_for_update()
    )
    if reservation is None:
        raise ReservationNotFoundError(request_key)
    return reservation


def _locked_balance(
    session: Session,
    reservation: UsageReservation,
) -> QuotaBalance:
    balance = session.scalar(
        select(QuotaBalance)
        .where(
            QuotaBalance.subscription_id == reservation.subscription_id,
            QuotaBalance.kind == reservation.kind,
        )
        .with_for_update()
    )
    if balance is None:
        raise QuotaBalanceNotFoundError(f"{reservation.subscription_id}:{reservation.kind}")
    return balance
