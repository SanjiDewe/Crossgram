"""Free Trial entitlement lifecycle and server-side admission rules."""

from datetime import UTC, datetime, timedelta
from uuid import UUID

from sqlalchemy import select
from sqlalchemy.orm import Session

from sanovabase.db.models import QuotaBalance, Subscription
from sanovabase.subscription.subscription_service import advance_subscription_lifecycle

FREE_TRIAL_PLAN_CODE = "sanovabase_free_trial"
FREE_TRIAL_TEXT_CHARACTERS = 40_000
FREE_TRIAL_STT_SECONDS = 1_800
FREE_TRIAL_TEXT_REQUESTS_PER_DAY = 15
FREE_TRIAL_VOICE_REQUESTS_PER_DAY = 5
FREE_TRIAL_TEXT_REQUEST_MAX_CHARACTERS = 1_500
FREE_TRIAL_VOICE_REQUEST_MAX_SECONDS = 60
FREE_TRIAL_DURATION = timedelta(days=7)


class FreeTrialRequestLimitExceededError(ValueError):
    pass


class FreeTrialUnavailableError(LookupError):
    pass


class FreeTrialTextQuotaExhaustedError(LookupError):
    pass


def resolve_ai_entitlement(
    session: Session,
    *,
    user_id: UUID,
    request_kind: str,
    request_units: int,
    now: datetime,
) -> Subscription:
    """Return the paid plan first, otherwise start/use the one-time trial.

    The caller invokes this after authentication, request-shape/audio checks,
    and successful AI admission. The first accepted AI request starts the
    seven-day trial clock even when a paid plan serves that request.
    """

    now_utc = _as_utc(now)
    active_paid = advance_subscription_lifecycle(session, user_id=user_id, now=now_utc)
    trial = session.scalar(
        select(Subscription)
        .where(
            Subscription.user_id == user_id,
            Subscription.plan_code == FREE_TRIAL_PLAN_CODE,
        )
        .with_for_update()
    )

    if trial is not None and trial.status == "trial_active":
        if _as_utc(trial.ends_at) <= now_utc:
            trial.status = "expired"
            session.flush()

    if trial is None:
        if active_paid is None:
            _validate_trial_request(request_kind, request_units)
        trial = _start_trial(session, user_id=user_id, now=now_utc)

    if active_paid is not None:
        return active_paid

    if trial.status != "trial_active" or _as_utc(trial.starts_at) > now_utc:
        raise FreeTrialUnavailableError(str(user_id))
    _validate_trial_request(request_kind, request_units)
    if request_kind == "voice":
        text_balance = session.scalar(
            select(QuotaBalance).where(
                QuotaBalance.subscription_id == trial.id,
                QuotaBalance.kind == "text_characters",
            )
        )
        if text_balance is None or (
            text_balance.limit_units - text_balance.consumed_units - text_balance.reserved_units
            <= 0
        ):
            raise FreeTrialTextQuotaExhaustedError(str(user_id))
    return trial


def _start_trial(session: Session, *, user_id: UUID, now: datetime) -> Subscription:
    trial = Subscription(
        user_id=user_id,
        plan_code=FREE_TRIAL_PLAN_CODE,
        activation_reference=None,
        status="trial_active",
        starts_at=now,
        ends_at=now + FREE_TRIAL_DURATION,
        queue_position=None,
        created_at=now,
    )
    session.add(trial)
    session.flush()
    session.add_all(
        [
            QuotaBalance(
                subscription_id=trial.id,
                kind="text_characters",
                limit_units=FREE_TRIAL_TEXT_CHARACTERS,
                consumed_units=0,
                reserved_units=0,
                updated_at=now,
            ),
            QuotaBalance(
                subscription_id=trial.id,
                kind="stt_seconds",
                limit_units=FREE_TRIAL_STT_SECONDS,
                consumed_units=0,
                reserved_units=0,
                updated_at=now,
            ),
        ]
    )
    session.flush()
    return trial


def _validate_trial_request(request_kind: str, request_units: int) -> None:
    if request_kind == "text" and request_units > FREE_TRIAL_TEXT_REQUEST_MAX_CHARACTERS:
        raise FreeTrialRequestLimitExceededError("text request exceeds free trial limit")
    if request_kind == "voice" and request_units > FREE_TRIAL_VOICE_REQUEST_MAX_SECONDS:
        raise FreeTrialRequestLimitExceededError("voice request exceeds free trial limit")
    if request_kind not in {"text", "voice"} or request_units <= 0:
        raise ValueError("invalid free trial request")


def _as_utc(value: datetime) -> datetime:
    if value.tzinfo is None:
        return value.replace(tzinfo=UTC)
    return value.astimezone(UTC)
