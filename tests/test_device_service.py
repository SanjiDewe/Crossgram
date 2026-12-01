from datetime import UTC, datetime, timedelta

import pytest
from sqlalchemy import create_engine, select
from sqlalchemy.orm import Session

from sanovabase.db.base import Base
from sanovabase.db.models import DeviceBinding, User
from sanovabase.identity.device_service import (
    DeviceKeyConflictError,
    replace_active_device,
)


@pytest.fixture
def session() -> Session:
    engine = create_engine("sqlite+pysqlite:///:memory:")
    Base.metadata.create_all(engine)
    with Session(engine) as value:
        yield value


def add_user(session: Session, telegram_user_id: int) -> User:
    user = User(
        oidc_subject=f"device-user-{telegram_user_id}",
        telegram_user_id=telegram_user_id,
        created_at=datetime.now(UTC),
    )
    session.add(user)
    session.commit()
    return user


def test_replacement_revokes_previous_device_atomically(session: Session) -> None:
    user = add_user(session, 1001)
    now = datetime.now(UTC)
    first = replace_active_device(
        session,
        user_id=user.id,
        public_key=b"a" * 32,
        now=now,
    )
    session.commit()

    second = replace_active_device(
        session,
        user_id=user.id,
        public_key=b"b" * 32,
        now=now + timedelta(minutes=1),
    )
    session.commit()

    session.refresh(first)
    session.refresh(second)
    active = session.scalars(
        select(DeviceBinding).where(
            DeviceBinding.user_id == user.id,
            DeviceBinding.revoked_at.is_(None),
        )
    ).all()

    assert first.revoked_at is not None
    assert second.revoked_at is None
    assert [device.id for device in active] == [second.id]


def test_same_device_is_idempotent(session: Session) -> None:
    user = add_user(session, 1002)
    now = datetime.now(UTC)
    first = replace_active_device(
        session,
        user_id=user.id,
        public_key=b"c" * 32,
        now=now,
    )
    session.commit()

    repeated = replace_active_device(
        session,
        user_id=user.id,
        public_key=b"c" * 32,
        now=now + timedelta(minutes=1),
    )
    session.commit()

    assert repeated.id == first.id
    assert session.query(DeviceBinding).count() == 1


def test_previously_revoked_device_can_become_active_again(session: Session) -> None:
    user = add_user(session, 1003)
    now = datetime.now(UTC)
    first = replace_active_device(
        session,
        user_id=user.id,
        public_key=b"d" * 32,
        now=now,
    )
    session.commit()
    second = replace_active_device(
        session,
        user_id=user.id,
        public_key=b"e" * 32,
        now=now + timedelta(minutes=1),
    )
    session.commit()

    returning = replace_active_device(
        session,
        user_id=user.id,
        public_key=b"d" * 32,
        now=now + timedelta(minutes=2),
    )
    session.commit()

    session.refresh(second)
    assert returning.id == first.id
    assert returning.revoked_at is None
    assert second.revoked_at is not None


def test_device_key_cannot_cross_users(session: Session) -> None:
    first_user = add_user(session, 1004)
    second_user = add_user(session, 1005)
    now = datetime.now(UTC)
    replace_active_device(
        session,
        user_id=first_user.id,
        public_key=b"f" * 32,
        now=now,
    )
    session.commit()

    with pytest.raises(DeviceKeyConflictError):
        replace_active_device(
            session,
            user_id=second_user.id,
            public_key=b"f" * 32,
            now=now,
        )
