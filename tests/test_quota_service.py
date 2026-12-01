from datetime import UTC, datetime, timedelta

import pytest
from sqlalchemy import create_engine, select
from sqlalchemy.orm import Session

from sanovabase.db.base import Base
from sanovabase.db.models import QuotaBalance, Subscription, UsageReservation, User
from sanovabase.subscription.quota_service import (
    InsufficientQuotaError,
    ReservationConflictError,
    release_quota,
    reserve_quota,
    settle_quota,
)


@pytest.fixture
def quota_state() -> tuple[Session, Subscription, QuotaBalance]:
    engine = create_engine("sqlite+pysqlite:///:memory:")
    Base.metadata.create_all(engine)
    session = Session(engine)
    now = datetime.now(UTC)
    user = User(oidc_subject="quota-user", telegram_user_id=2001, created_at=now)
    session.add(user)
    session.flush()
    subscription = Subscription(
        user_id=user.id,
        plan_code="test-plan",
        status="active",
        starts_at=now,
        ends_at=now + timedelta(days=7),
        queue_position=None,
        created_at=now,
    )
    session.add(subscription)
    session.flush()
    balance = QuotaBalance(
        subscription_id=subscription.id,
        kind="text_characters",
        limit_units=100,
        consumed_units=0,
        reserved_units=0,
        updated_at=now,
    )
    session.add(balance)
    session.commit()
    yield session, subscription, balance
    session.close()


def test_repeated_request_key_reserves_only_once(
    quota_state: tuple[Session, Subscription, QuotaBalance],
) -> None:
    session, subscription, balance = quota_state
    now = datetime.now(UTC)
    first = reserve_quota(
        session,
        request_key="request-1",
        subscription_id=subscription.id,
        kind="text_characters",
        units=40,
        now=now,
    )
    repeated = reserve_quota(
        session,
        request_key="request-1",
        subscription_id=subscription.id,
        kind="text_characters",
        units=40,
        now=now,
    )
    session.commit()

    session.refresh(balance)
    assert repeated.id == first.id
    assert balance.reserved_units == 40
    assert session.query(UsageReservation).count() == 1


def test_request_key_reuse_with_different_units_is_rejected(
    quota_state: tuple[Session, Subscription, QuotaBalance],
) -> None:
    session, subscription, _ = quota_state
    now = datetime.now(UTC)
    reserve_quota(
        session,
        request_key="request-conflict",
        subscription_id=subscription.id,
        kind="text_characters",
        units=40,
        now=now,
    )

    with pytest.raises(ReservationConflictError):
        reserve_quota(
            session,
            request_key="request-conflict",
            subscription_id=subscription.id,
            kind="text_characters",
            units=41,
            now=now,
        )


def test_settlement_uses_actual_units_and_is_idempotent(
    quota_state: tuple[Session, Subscription, QuotaBalance],
) -> None:
    session, subscription, balance = quota_state
    now = datetime.now(UTC)
    reserve_quota(
        session,
        request_key="request-settle",
        subscription_id=subscription.id,
        kind="text_characters",
        units=40,
        now=now,
    )
    settled = settle_quota(
        session,
        request_key="request-settle",
        actual_units=27,
        now=now,
    )
    repeated = settle_quota(
        session,
        request_key="request-settle",
        actual_units=27,
        now=now,
    )
    session.commit()

    session.refresh(balance)
    assert repeated.id == settled.id
    assert settled.status == "settled"
    assert balance.reserved_units == 0
    assert balance.consumed_units == 27


def test_release_returns_reserved_units_without_consumption(
    quota_state: tuple[Session, Subscription, QuotaBalance],
) -> None:
    session, subscription, balance = quota_state
    now = datetime.now(UTC)
    reserve_quota(
        session,
        request_key="request-release",
        subscription_id=subscription.id,
        kind="text_characters",
        units=40,
        now=now,
    )
    released = release_quota(session, request_key="request-release", now=now)
    repeated = release_quota(session, request_key="request-release", now=now)
    session.commit()

    session.refresh(balance)
    assert repeated.id == released.id
    assert released.status == "released"
    assert balance.reserved_units == 0
    assert balance.consumed_units == 0


def test_insufficient_quota_does_not_create_reservation(
    quota_state: tuple[Session, Subscription, QuotaBalance],
) -> None:
    session, subscription, balance = quota_state

    with pytest.raises(InsufficientQuotaError):
        reserve_quota(
            session,
            request_key="request-too-large",
            subscription_id=subscription.id,
            kind="text_characters",
            units=101,
            now=datetime.now(UTC),
        )

    assert balance.reserved_units == 0
    assert session.scalar(select(UsageReservation)) is None


def test_actual_usage_cannot_exceed_reservation(
    quota_state: tuple[Session, Subscription, QuotaBalance],
) -> None:
    session, subscription, _ = quota_state
    now = datetime.now(UTC)
    reserve_quota(
        session,
        request_key="request-over-settle",
        subscription_id=subscription.id,
        kind="text_characters",
        units=20,
        now=now,
    )

    with pytest.raises(ReservationConflictError):
        settle_quota(
            session,
            request_key="request-over-settle",
            actual_units=21,
            now=now,
        )
