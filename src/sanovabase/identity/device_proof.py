"""Single-use Ed25519 device challenge and proof verification."""

import hashlib
import secrets
from dataclasses import dataclass
from datetime import datetime, timedelta
from uuid import UUID

from cryptography.exceptions import InvalidSignature
from cryptography.hazmat.primitives.asymmetric.ed25519 import Ed25519PublicKey
from sqlalchemy import select
from sqlalchemy.orm import Session

from sanovabase.db.models import DeviceBinding, DeviceChallenge, User
from sanovabase.identity.device_service import public_key_thumbprint, replace_active_device

_PROOF_DOMAIN = b"sanovabase-device-proof-v1\x00"


class DeviceChallengeNotFoundError(LookupError):
    pass


class DeviceChallengeExpiredError(RuntimeError):
    pass


class DeviceChallengeReplayError(RuntimeError):
    pass


class InvalidDeviceProofError(RuntimeError):
    pass


@dataclass(frozen=True, slots=True)
class IssuedDeviceChallenge:
    id: UUID
    nonce: bytes
    expires_at: datetime

    @property
    def signing_payload(self) -> bytes:
        return device_proof_payload(self.id, self.nonce)


def issue_device_challenge(
    session: Session,
    *,
    user_id: UUID,
    public_key: bytes,
    now: datetime,
    ttl: timedelta = timedelta(minutes=5),
) -> IssuedDeviceChallenge:
    if len(public_key) != 32:
        raise ValueError("Ed25519 public key must be exactly 32 bytes")
    if ttl <= timedelta(0):
        raise ValueError("challenge ttl must be positive")
    if session.get(User, user_id) is None:
        raise LookupError(str(user_id))

    nonce = secrets.token_bytes(32)
    challenge = DeviceChallenge(
        user_id=user_id,
        public_key=public_key,
        public_key_thumbprint=public_key_thumbprint(public_key),
        nonce_hash=hashlib.sha256(nonce).digest(),
        created_at=now,
        expires_at=now + ttl,
        consumed_at=None,
    )
    session.add(challenge)
    session.flush()
    return IssuedDeviceChallenge(
        id=challenge.id,
        nonce=nonce,
        expires_at=challenge.expires_at,
    )


def verify_and_bind_device(
    session: Session,
    *,
    challenge_id: UUID,
    nonce: bytes,
    signature: bytes,
    now: datetime,
) -> DeviceBinding:
    """Consume a valid proof and atomically replace the active device."""

    challenge = session.scalar(
        select(DeviceChallenge)
        .where(DeviceChallenge.id == challenge_id)
        .with_for_update()
    )
    if challenge is None:
        raise DeviceChallengeNotFoundError(str(challenge_id))
    if challenge.consumed_at is not None:
        raise DeviceChallengeReplayError(str(challenge_id))
    if _is_expired(challenge.expires_at, now):
        raise DeviceChallengeExpiredError(str(challenge_id))
    if not secrets.compare_digest(challenge.nonce_hash, hashlib.sha256(nonce).digest()):
        raise InvalidDeviceProofError("nonce does not match challenge")

    try:
        Ed25519PublicKey.from_public_bytes(challenge.public_key).verify(
            signature,
            device_proof_payload(challenge.id, nonce),
        )
    except (InvalidSignature, ValueError) as error:
        raise InvalidDeviceProofError("invalid Ed25519 signature") from error

    challenge.consumed_at = now
    binding = replace_active_device(
        session,
        user_id=challenge.user_id,
        public_key=challenge.public_key,
        now=now,
    )
    session.flush()
    return binding


def device_proof_payload(challenge_id: UUID, nonce: bytes) -> bytes:
    return _PROOF_DOMAIN + challenge_id.bytes + nonce


def _is_expired(expires_at: datetime, now: datetime) -> bool:
    # SQLite strips tzinfo even for timezone=True; PostgreSQL preserves it.
    if expires_at.tzinfo is None and now.tzinfo is not None:
        now = now.replace(tzinfo=None)
    return now >= expires_at
