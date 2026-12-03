from datetime import UTC, datetime, timedelta
from decimal import Decimal
from uuid import uuid4

import pytest
from sqlalchemy import create_engine
from sqlalchemy.exc import IntegrityError
from sqlalchemy.orm import Session

from sanovabase.db.base import Base
from sanovabase.db.models import (
    DeviceBinding,
    PaymentInvoice,
    QuotaBalance,
    Subscription,
    SupportCase,
    User,
)

TEST_ASSET_IDENTIFIER = "0xtest-contract"


@pytest.fixture
def session() -> Session:
    engine = create_engine("sqlite+pysqlite:///:memory:")
    Base.metadata.create_all(engine)
    with Session(engine) as value:
        yield value


def create_user(session: Session) -> User:
    user = User(
        oidc_subject=f"database-user-{uuid4()}",
        telegram_user_id=123456789,
        created_at=datetime.now(UTC),
    )
    session.add(user)
    session.commit()
    return user


def test_only_one_active_device_binding_per_user(session: Session) -> None:
    user = create_user(session)
    now = datetime.now(UTC)
    session.add(
        DeviceBinding(
            user_id=user.id,
            public_key_thumbprint="device-a",
            public_key=b"a" * 32,
            created_at=now,
        )
    )
    session.commit()

    session.add(
        DeviceBinding(
            user_id=user.id,
            public_key_thumbprint="device-b",
            public_key=b"b" * 32,
            created_at=now,
        )
    )

    with pytest.raises(IntegrityError):
        session.commit()


def test_quota_reservation_cannot_exceed_limit(session: Session) -> None:
    user = create_user(session)
    now = datetime.now(UTC)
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
    session.commit()

    session.add(
        QuotaBalance(
            subscription_id=subscription.id,
            kind="text_characters",
            limit_units=100,
            consumed_units=90,
            reserved_units=11,
            updated_at=now,
        )
    )

    with pytest.raises(IntegrityError):
        session.commit()


def test_metadata_schema_has_no_content_payload_columns() -> None:
    forbidden = {"message", "audio", "transcription", "prompt", "context", "translation"}
    column_names = {
        column.name.lower() for table in Base.metadata.tables.values() for column in table.columns
    }

    assert forbidden.isdisjoint(column_names)


def test_support_case_status_is_bounded_and_content_free(session: Session) -> None:
    user = create_user(session)
    now = datetime.now(UTC)
    case = SupportCase(
        user_id=user.id,
        category="payment",
        status="open",
        admin_note="invoice metadata reviewed",
        action_taken=None,
        outcome=None,
        created_at=now,
        updated_at=now,
        resolved_at=None,
    )
    session.add(case)
    session.commit()

    assert case.id is not None
    assert case.status == "open"
    assert not any(
        name in {"message", "audio", "transcription", "prompt", "context", "translation"}
        for name in case.__table__.columns.keys()
    )

    session.add(
        SupportCase(
            user_id=user.id,
            category="payment",
            status="closed",
            admin_note=None,
            action_taken=None,
            outcome=None,
            created_at=now,
            updated_at=now,
            resolved_at=None,
        )
    )
    with pytest.raises(IntegrityError):
        session.commit()


def test_revoked_device_allows_replacement(session: Session) -> None:
    user = create_user(session)
    now = datetime.now(UTC)
    old_device = DeviceBinding(
        user_id=user.id,
        public_key_thumbprint="device-old",
        public_key=b"o" * 32,
        created_at=now,
        revoked_at=now,
    )
    new_device = DeviceBinding(
        user_id=user.id,
        public_key_thumbprint=f"device-{uuid4()}",
        public_key=b"n" * 32,
        created_at=now,
    )
    session.add_all([old_device, new_device])

    session.commit()

    assert old_device.revoked_at is not None
    assert new_device.revoked_at is None


def test_invoice_transfer_amount_must_equal_expected_amount_plus_fee(
    session: Session,
) -> None:
    user = create_user(session)
    now = datetime.now(UTC)
    session.add(
        PaymentInvoice(
            user_id=user.id,
            subscription_id=None,
            paid_entitlement_id=None,
            plan_code="sanovabase_7d",
            status="pending",
            completion_mode=None,
            network="ethereum-mainnet",
            asset="USDC",
            token_contract=TEST_ASSET_IDENTIFIER,
            recipient_address="0xowner",
            fiat_currency="USD",
            fiat_amount=Decimal("10"),
            quoted_asset_per_fiat=Decimal("1"),
            expected_received_amount=Decimal("10"),
            network_fee_amount=Decimal("0.1"),
            transfer_amount=Decimal("10"),
            price_source="test-source",
            price_observed_at=now,
            created_at=now,
            expires_at=now + timedelta(minutes=30),
            completed_at=None,
        )
    )

    with pytest.raises(IntegrityError):
        session.commit()
