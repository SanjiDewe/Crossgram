from datetime import UTC, datetime, timedelta
from uuid import UUID, uuid4

import pytest
from sqlalchemy import create_engine, select
from sqlalchemy.orm import Session, sessionmaker

from sanovabase.db.base import Base
from sanovabase.db.models import (
    QuotaBalance,
    Subscription,
    TrialDailyRequestUsage,
    User,
)
from sanovabase.subscription.free_trial_service import (
    FREE_TRIAL_DURATION,
    FREE_TRIAL_PLAN_CODE,
    FREE_TRIAL_STT_SECONDS,
    FREE_TRIAL_TEXT_CHARACTERS,
    FreeTrialRequestLimitExceededError,
    FreeTrialTextQuotaExhaustedError,
    FreeTrialUnavailableError,
    resolve_ai_entitlement,
)
from sanovabase.subscription.quota_service import (
    InsufficientQuotaError,
    TrialDailyRequestLimitExceededError,
    reserve_quota,
)
from sanovabase.subscription.subscription_service import activate_verified_purchase


@pytest.fixture
def trial_state() -> tuple[sessionmaker[Session], User, datetime]:
    engine = create_engine("sqlite+pysqlite:///:memory:")
    Base.metadata.create_all(engine)
    factory = sessionmaker(engine, expire_on_commit=False)
    now = datetime(2026, 12, 7, 12, tzinfo=UTC)
    user = User(
        oidc_subject=f"trial-{uuid4()}",
        telegram_user_id=7001,
        created_at=now,
    )
    with factory.begin() as session:
        session.add(user)
    yield factory, user, now
    engine.dispose()


def _resolve(
    session: Session,
    *,
    user_id: UUID,
    now: datetime,
    kind: str = "text",
    units: int = 1,
) -> Subscription:
    return resolve_ai_entitlement(
        session,
        user_id=user_id,
        request_kind=kind,
        request_units=units,
        now=now,
    )


def test_first_accepted_request_starts_one_trial_for_telegram_account(
    trial_state: tuple[sessionmaker[Session], User, datetime],
) -> None:
    factory, user, now = trial_state
    with factory.begin() as session:
        first = _resolve(session, user_id=user.id, now=now)
    with factory.begin() as session:
        repeated = _resolve(session, user_id=user.id, now=now + timedelta(minutes=1))

    assert first.id == repeated.id
    assert first.plan_code == FREE_TRIAL_PLAN_CODE
    assert first.status == "trial_active"
    assert first.starts_at == now
    assert first.ends_at == now + FREE_TRIAL_DURATION
    with factory() as session:
        balances = {
            item.kind: item
            for item in session.scalars(
                select(QuotaBalance).where(QuotaBalance.subscription_id == first.id)
            )
        }
        assert balances["text_characters"].limit_units == FREE_TRIAL_TEXT_CHARACTERS
        assert balances["stt_seconds"].limit_units == FREE_TRIAL_STT_SECONDS
        assert (
            session.scalar(
                select(Subscription).where(
                    Subscription.user_id == user.id,
                    Subscription.plan_code == FREE_TRIAL_PLAN_CODE,
                )
            )
            is not None
        )


def test_paid_plan_has_priority_but_first_paid_request_starts_trial_clock(
    trial_state: tuple[sessionmaker[Session], User, datetime],
) -> None:
    factory, user, now = trial_state
    with factory.begin() as session:
        paid = activate_verified_purchase(
            session,
            user_id=user.id,
            plan_code="sanovabase_7d",
            activation_reference="trial-paid-priority",
            now=now,
        )
        paid.ends_at = now + timedelta(days=1)
    with factory.begin() as session:
        selected = _resolve(session, user_id=user.id, now=now + timedelta(minutes=2))
        trial = session.scalar(
            select(Subscription).where(
                Subscription.user_id == user.id,
                Subscription.plan_code == FREE_TRIAL_PLAN_CODE,
            )
        )
        assert selected.id == paid.id
        assert trial is not None
        trial_id = trial.id
    with factory() as session:
        trial_balance = session.scalar(
            select(QuotaBalance).where(
                QuotaBalance.subscription_id == trial_id,
                QuotaBalance.kind == "text_characters",
            )
        )
        assert trial_balance is not None and trial_balance.consumed_units == 0

    with factory.begin() as session:
        selected = _resolve(
            session,
            user_id=user.id,
            now=now + timedelta(days=2),
        )
    assert selected.id == trial_id
    assert selected.ends_at.replace(tzinfo=UTC) == now + timedelta(minutes=2) + FREE_TRIAL_DURATION


def test_expired_trial_is_never_reissued(
    trial_state: tuple[sessionmaker[Session], User, datetime],
) -> None:
    factory, user, now = trial_state
    with factory.begin() as session:
        trial = _resolve(session, user_id=user.id, now=now)
        trial_id = trial.id
    with factory.begin() as session, pytest.raises(FreeTrialUnavailableError):
        _resolve(
            session,
            user_id=user.id,
            now=now + FREE_TRIAL_DURATION + timedelta(seconds=1),
        )
    with factory() as session:
        rows = list(
            session.scalars(
                select(Subscription).where(
                    Subscription.user_id == user.id,
                    Subscription.plan_code == FREE_TRIAL_PLAN_CODE,
                )
            )
        )
        assert len(rows) == 1
        assert rows[0].id == trial_id
        assert rows[0].status == "expired"


@pytest.mark.parametrize(
    ("kind", "units"),
    [("text", 1_501), ("voice", 61)],
)
def test_per_request_limit_does_not_start_a_trial(
    trial_state: tuple[sessionmaker[Session], User, datetime],
    kind: str,
    units: int,
) -> None:
    factory, user, now = trial_state
    with factory.begin() as session, pytest.raises(FreeTrialRequestLimitExceededError):
        _resolve(session, user_id=user.id, now=now, kind=kind, units=units)
    with factory() as session:
        assert session.scalar(select(Subscription)) is None


def test_text_quota_exhaustion_blocks_voice_before_stt_work(
    trial_state: tuple[sessionmaker[Session], User, datetime],
) -> None:
    factory, user, now = trial_state
    with factory.begin() as session:
        trial = _resolve(session, user_id=user.id, now=now)
        text_balance = session.scalar(
            select(QuotaBalance).where(
                QuotaBalance.subscription_id == trial.id,
                QuotaBalance.kind == "text_characters",
            )
        )
        assert text_balance is not None
        text_balance.consumed_units = text_balance.limit_units
    with factory.begin() as session, pytest.raises(FreeTrialTextQuotaExhaustedError):
        _resolve(session, user_id=user.id, now=now + timedelta(minutes=1), kind="voice", units=8)


def test_daily_trial_request_limit_is_atomic_and_resets_at_utc_midnight(
    trial_state: tuple[sessionmaker[Session], User, datetime],
) -> None:
    factory, user, now = trial_state
    with factory.begin() as session:
        trial = _resolve(session, user_id=user.id, now=now)
        trial_id = trial.id
    for index in range(15):
        with factory.begin() as session:
            reserve_quota(
                session,
                request_key=f"daily-text-{index}",
                subscription_id=trial_id,
                kind="text_characters",
                units=1,
                now=now,
                daily_request_kind="text",
            )
    with factory.begin() as session, pytest.raises(TrialDailyRequestLimitExceededError):
        reserve_quota(
            session,
            request_key="daily-text-over-limit",
            subscription_id=trial_id,
            kind="text_characters",
            units=1,
            now=now,
            daily_request_kind="text",
        )

    tomorrow = datetime(2026, 12, 8, 0, 0, tzinfo=UTC)
    with factory.begin() as session:
        reserve_quota(
            session,
            request_key="daily-text-next-utc-day",
            subscription_id=trial_id,
            kind="text_characters",
            units=1,
            now=tomorrow,
            daily_request_kind="text",
        )
    with factory() as session:
        daily = list(
            session.scalars(
                select(TrialDailyRequestUsage)
                .where(TrialDailyRequestUsage.subscription_id == trial_id)
                .order_by(TrialDailyRequestUsage.usage_date)
            )
        )
        assert [item.request_count for item in daily] == [15, 1]


def test_idempotent_reservation_does_not_consume_daily_request_twice(
    trial_state: tuple[sessionmaker[Session], User, datetime],
) -> None:
    factory, user, now = trial_state
    with factory.begin() as session:
        trial = _resolve(session, user_id=user.id, now=now)
        trial_id = trial.id
    for _ in range(2):
        with factory.begin() as session:
            reserve_quota(
                session,
                request_key="daily-text-idempotent",
                subscription_id=trial_id,
                kind="text_characters",
                units=4,
                now=now,
                daily_request_kind="text",
            )
    with factory() as session:
        daily = session.scalar(select(TrialDailyRequestUsage))
        assert daily is not None and daily.request_count == 1
        balance = session.scalar(
            select(QuotaBalance).where(
                QuotaBalance.subscription_id == trial_id,
                QuotaBalance.kind == "text_characters",
            )
        )
        assert balance is not None and balance.reserved_units == 4


def test_trial_aggregate_quota_remains_a_hard_reservation_boundary(
    trial_state: tuple[sessionmaker[Session], User, datetime],
) -> None:
    factory, user, now = trial_state
    with factory.begin() as session:
        trial = _resolve(session, user_id=user.id, now=now)
        trial_id = trial.id
        balance = session.scalar(
            select(QuotaBalance).where(
                QuotaBalance.subscription_id == trial_id,
                QuotaBalance.kind == "text_characters",
            )
        )
        assert balance is not None
        balance.consumed_units = balance.limit_units - 1
    with factory.begin() as session:
        reserve_quota(
            session,
            request_key="trial-last-character",
            subscription_id=trial_id,
            kind="text_characters",
            units=1,
            now=now,
        )
    with factory.begin() as session, pytest.raises(InsufficientQuotaError):
        reserve_quota(
            session,
            request_key="trial-over-total",
            subscription_id=trial_id,
            kind="text_characters",
            units=1,
            now=now,
        )
