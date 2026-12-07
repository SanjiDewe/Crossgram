"""Authenticated subscription and quota metadata endpoint."""

from datetime import UTC, datetime
from typing import Annotated

import jwt
from fastapi import APIRouter, Header, HTTPException
from pydantic import BaseModel
from sqlalchemy import select

from sanovabase.api.auth_routes import AuthDependency
from sanovabase.db.models import (
    PaidEntitlement,
    QuotaBalance,
    Subscription,
    TrialDailyRequestUsage,
)
from sanovabase.identity.request_proof import (
    InvalidRequestProofError,
    RequestProofReplayError,
    verify_request_proof,
)
from sanovabase.subscription.free_trial_service import (
    FREE_TRIAL_PLAN_CODE,
    FREE_TRIAL_STT_SECONDS,
    FREE_TRIAL_TEXT_CHARACTERS,
    FREE_TRIAL_TEXT_REQUESTS_PER_DAY,
    FREE_TRIAL_VOICE_REQUESTS_PER_DAY,
)
from sanovabase.subscription.subscription_service import advance_subscription_lifecycle

router = APIRouter(prefix="/v1/subscription", tags=["subscription"])


class QuotaOverview(BaseModel):
    kind: str
    limit_units: int
    consumed_units: int
    reserved_units: int
    remaining_units: int


class SubscriptionOverviewItem(BaseModel):
    plan_code: str
    status: str
    starts_at: datetime
    ends_at: datetime
    queue_position: int | None
    quotas: list[QuotaOverview]


class PaidWaitingCapacityItem(BaseModel):
    plan_code: str
    paid_at: datetime
    waiting_position: int


class DailyRequestOverview(BaseModel):
    kind: str
    limit_requests: int
    used_requests: int
    remaining_requests: int


class FreeTrialOverviewItem(BaseModel):
    status: str
    starts_at: datetime | None
    ends_at: datetime | None
    quotas: list[QuotaOverview]
    daily_requests: list[DailyRequestOverview]


class SubscriptionOverviewResponse(BaseModel):
    active: SubscriptionOverviewItem | None
    queued: list[SubscriptionOverviewItem]
    paid_waiting_capacity: list[PaidWaitingCapacityItem]
    trial: FreeTrialOverviewItem
    queue_capacity: int = 3


@router.get("", response_model=SubscriptionOverviewResponse)
def subscription_overview(
    runtime: AuthDependency,
    authorization: Annotated[str | None, Header()] = None,
    dpop: Annotated[str | None, Header(alias="DPoP")] = None,
) -> SubscriptionOverviewResponse:
    access_token = _dpop_access_token(authorization)
    if dpop is None:
        raise HTTPException(status_code=401, detail="DPoP proof is required")
    now = datetime.now(UTC)
    try:
        with runtime.session_factory.begin() as session:
            proof = verify_request_proof(
                session,
                access_token=access_token,
                proof_token=dpop,
                method="GET",
                target="/v1/subscription",
                access_verification_key=runtime.signing_key.public_key(),
                issuer=runtime.issuer,
                audience=runtime.audience,
                now=now,
            )
            user_id = proof.app_session.user_id
            advance_subscription_lifecycle(session, user_id=user_id, now=now)
            subscriptions = list(
                session.scalars(
                    select(Subscription)
                    .where(
                        Subscription.user_id == user_id,
                        Subscription.status.in_(("active", "queued")),
                    )
                    .order_by(Subscription.queue_position)
                )
            )
            subscription_ids = [item.id for item in subscriptions]
            balances = (
                list(
                    session.scalars(
                        select(QuotaBalance)
                        .where(QuotaBalance.subscription_id.in_(subscription_ids))
                        .order_by(QuotaBalance.kind)
                    )
                )
                if subscription_ids
                else []
            )
            quotas_by_subscription: dict[object, list[QuotaBalance]] = {}
            for balance in balances:
                quotas_by_subscription.setdefault(balance.subscription_id, []).append(balance)
            items = [
                _overview_item(item, quotas_by_subscription.get(item.id, []))
                for item in subscriptions
            ]
            waiting = list(
                session.scalars(
                    select(PaidEntitlement)
                    .where(
                        PaidEntitlement.user_id == user_id,
                        PaidEntitlement.status == "waiting_capacity",
                    )
                    .order_by(PaidEntitlement.paid_at, PaidEntitlement.id)
                )
            )
            trial = session.scalar(
                select(Subscription)
                .where(
                    Subscription.user_id == user_id,
                    Subscription.plan_code == FREE_TRIAL_PLAN_CODE,
                )
                .with_for_update()
            )
            if (
                trial is not None
                and trial.status == "trial_active"
                and _as_utc(trial.ends_at) <= now
            ):
                trial.status = "expired"
                session.flush()
            trial_balances = (
                list(
                    session.scalars(
                        select(QuotaBalance)
                        .where(QuotaBalance.subscription_id == trial.id)
                        .order_by(QuotaBalance.kind)
                    )
                )
                if trial is not None
                else []
            )
            daily_rows = (
                list(
                    session.scalars(
                        select(TrialDailyRequestUsage).where(
                            TrialDailyRequestUsage.subscription_id == trial.id,
                            TrialDailyRequestUsage.usage_date == now.date(),
                        )
                    )
                )
                if trial is not None
                else []
            )
    except (jwt.PyJWTError, InvalidRequestProofError, RequestProofReplayError) as error:
        raise HTTPException(status_code=401, detail="subscription authorization failed") from error

    return SubscriptionOverviewResponse(
        active=next((item for item in items if item.status == "active"), None),
        queued=[item for item in items if item.status == "queued"],
        paid_waiting_capacity=[
            PaidWaitingCapacityItem(
                plan_code=item.plan_code,
                paid_at=_as_utc(item.paid_at),
                waiting_position=position,
            )
            for position, item in enumerate(waiting, start=1)
        ],
        trial=_trial_overview(trial, trial_balances, daily_rows),
    )


def _overview_item(
    subscription: Subscription,
    balances: list[QuotaBalance],
) -> SubscriptionOverviewItem:
    return SubscriptionOverviewItem(
        plan_code=subscription.plan_code,
        status=subscription.status,
        starts_at=_as_utc(subscription.starts_at),
        ends_at=_as_utc(subscription.ends_at),
        queue_position=subscription.queue_position,
        quotas=[
            QuotaOverview(
                kind=balance.kind,
                limit_units=balance.limit_units,
                consumed_units=balance.consumed_units,
                reserved_units=balance.reserved_units,
                remaining_units=(
                    balance.limit_units - balance.consumed_units - balance.reserved_units
                ),
            )
            for balance in balances
        ],
    )


def _trial_overview(
    trial: Subscription | None,
    balances: list[QuotaBalance],
    daily_rows: list[TrialDailyRequestUsage],
) -> FreeTrialOverviewItem:
    limits = {
        "text_characters": FREE_TRIAL_TEXT_CHARACTERS,
        "stt_seconds": FREE_TRIAL_STT_SECONDS,
    }
    by_kind = {item.kind: item for item in balances}
    quotas = [
        QuotaOverview(
            kind=kind,
            limit_units=(balance.limit_units if balance is not None else limit),
            consumed_units=(balance.consumed_units if balance is not None else 0),
            reserved_units=(balance.reserved_units if balance is not None else 0),
            remaining_units=(
                balance.limit_units - balance.consumed_units - balance.reserved_units
                if balance is not None
                else limit
            ),
        )
        for kind, limit in limits.items()
        for balance in [by_kind.get(kind)]
    ]
    daily_limits = {
        "text": FREE_TRIAL_TEXT_REQUESTS_PER_DAY,
        "voice": FREE_TRIAL_VOICE_REQUESTS_PER_DAY,
    }
    daily_by_kind = {item.kind: item.request_count for item in daily_rows}
    daily_requests = [
        DailyRequestOverview(
            kind=kind,
            limit_requests=limit,
            used_requests=daily_by_kind.get(kind, 0),
            remaining_requests=limit - daily_by_kind.get(kind, 0),
        )
        for kind, limit in daily_limits.items()
    ]
    if trial is None:
        status = "eligible"
        starts_at = None
        ends_at = None
    else:
        starts_at = _as_utc(trial.starts_at)
        ends_at = _as_utc(trial.ends_at)
        text_balance = by_kind.get("text_characters")
        if trial.status == "expired":
            status = "expired"
        elif text_balance is not None and (
            text_balance.limit_units - text_balance.consumed_units - text_balance.reserved_units
            <= 0
        ):
            status = "exhausted"
        else:
            status = "active"
    return FreeTrialOverviewItem(
        status=status,
        starts_at=starts_at,
        ends_at=ends_at,
        quotas=quotas,
        daily_requests=daily_requests,
    )


def _as_utc(value: datetime) -> datetime:
    if value.tzinfo is None:
        return value.replace(tzinfo=UTC)
    return value.astimezone(UTC)


def _dpop_access_token(authorization: str | None) -> str:
    if authorization is None:
        raise HTTPException(status_code=401, detail="DPoP authorization is required")
    scheme, separator, value = authorization.partition(" ")
    if separator != " " or scheme != "DPoP" or not value:
        raise HTTPException(status_code=401, detail="invalid authorization scheme")
    return value
