from datetime import UTC, datetime, timedelta

import pytest
from cryptography.hazmat.primitives.asymmetric.ed25519 import Ed25519PrivateKey
from cryptography.hazmat.primitives.serialization import Encoding, PublicFormat
from sqlalchemy import create_engine
from sqlalchemy.orm import Session

from sanovabase.db.base import Base
from sanovabase.db.models import User
from sanovabase.identity.device_proof import (
    DeviceChallengeExpiredError,
    DeviceChallengeReplayError,
    InvalidDeviceProofError,
    issue_device_challenge,
    verify_and_bind_device,
)


@pytest.fixture
def session_and_user() -> tuple[Session, User]:
    engine = create_engine("sqlite+pysqlite:///:memory:")
    Base.metadata.create_all(engine)
    session = Session(engine)
    user = User(oidc_subject="proof-user", telegram_user_id=3001, created_at=datetime.now(UTC))
    session.add(user)
    session.commit()
    yield session, user
    session.close()


def public_bytes(private_key: Ed25519PrivateKey) -> bytes:
    return private_key.public_key().public_bytes(Encoding.Raw, PublicFormat.Raw)


def test_valid_proof_is_consumed_and_binds_device(
    session_and_user: tuple[Session, User],
) -> None:
    session, user = session_and_user
    private_key = Ed25519PrivateKey.generate()
    now = datetime.now(UTC)
    challenge = issue_device_challenge(
        session,
        user_id=user.id,
        public_key=public_bytes(private_key),
        now=now,
    )
    signature = private_key.sign(challenge.signing_payload)

    binding = verify_and_bind_device(
        session,
        challenge_id=challenge.id,
        nonce=challenge.nonce,
        signature=signature,
        now=now,
    )
    session.commit()

    assert binding.user_id == user.id
    assert binding.public_key == public_bytes(private_key)
    assert binding.revoked_at is None


def test_challenge_cannot_be_replayed(
    session_and_user: tuple[Session, User],
) -> None:
    session, user = session_and_user
    private_key = Ed25519PrivateKey.generate()
    now = datetime.now(UTC)
    challenge = issue_device_challenge(
        session,
        user_id=user.id,
        public_key=public_bytes(private_key),
        now=now,
    )
    signature = private_key.sign(challenge.signing_payload)
    verify_and_bind_device(
        session,
        challenge_id=challenge.id,
        nonce=challenge.nonce,
        signature=signature,
        now=now,
    )
    session.commit()

    with pytest.raises(DeviceChallengeReplayError):
        verify_and_bind_device(
            session,
            challenge_id=challenge.id,
            nonce=challenge.nonce,
            signature=signature,
            now=now,
        )


def test_wrong_nonce_is_rejected_without_consuming_challenge(
    session_and_user: tuple[Session, User],
) -> None:
    session, user = session_and_user
    private_key = Ed25519PrivateKey.generate()
    now = datetime.now(UTC)
    challenge = issue_device_challenge(
        session,
        user_id=user.id,
        public_key=public_bytes(private_key),
        now=now,
    )
    wrong_nonce = b"x" * 32
    signature = private_key.sign(challenge.signing_payload)

    with pytest.raises(InvalidDeviceProofError):
        verify_and_bind_device(
            session,
            challenge_id=challenge.id,
            nonce=wrong_nonce,
            signature=signature,
            now=now,
        )


def test_signature_from_another_key_is_rejected(
    session_and_user: tuple[Session, User],
) -> None:
    session, user = session_and_user
    expected_key = Ed25519PrivateKey.generate()
    attacker_key = Ed25519PrivateKey.generate()
    now = datetime.now(UTC)
    challenge = issue_device_challenge(
        session,
        user_id=user.id,
        public_key=public_bytes(expected_key),
        now=now,
    )

    with pytest.raises(InvalidDeviceProofError):
        verify_and_bind_device(
            session,
            challenge_id=challenge.id,
            nonce=challenge.nonce,
            signature=attacker_key.sign(challenge.signing_payload),
            now=now,
        )


def test_expired_challenge_is_rejected(
    session_and_user: tuple[Session, User],
) -> None:
    session, user = session_and_user
    private_key = Ed25519PrivateKey.generate()
    now = datetime.now(UTC)
    challenge = issue_device_challenge(
        session,
        user_id=user.id,
        public_key=public_bytes(private_key),
        now=now,
        ttl=timedelta(seconds=1),
    )

    with pytest.raises(DeviceChallengeExpiredError):
        verify_and_bind_device(
            session,
            challenge_id=challenge.id,
            nonce=challenge.nonce,
            signature=private_key.sign(challenge.signing_payload),
            now=now + timedelta(seconds=1),
        )
