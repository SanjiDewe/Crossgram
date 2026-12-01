from datetime import UTC, datetime, timedelta

import jwt
import pytest
from cryptography.hazmat.primitives.asymmetric.ed25519 import Ed25519PrivateKey
from sqlalchemy import create_engine, select
from sqlalchemy.orm import Session

from sanovabase.db.base import Base
from sanovabase.db.models import AppSession, DeviceBinding, RefreshCredential, User
from sanovabase.identity.device_service import replace_active_device
from sanovabase.identity.token_service import (
    InactiveSessionError,
    RefreshReplayDetected,
    TokenPair,
    issue_token_session,
    revoke_app_session,
    rotate_refresh_token,
    verify_access_token,
)

ISSUER = "https://api.sanovabase.example"
AUDIENCE = "sanovabase-client"


@pytest.fixture
def identity() -> tuple[Session, DeviceBinding, Ed25519PrivateKey, datetime]:
    engine = create_engine("sqlite+pysqlite:///:memory:")
    Base.metadata.create_all(engine)
    session = Session(engine)
    now = datetime.now(UTC)
    user = User(oidc_subject="token-user", telegram_user_id=7001, created_at=now)
    session.add(user)
    session.flush()
    binding = replace_active_device(
        session,
        user_id=user.id,
        public_key=b"k" * 32,
        now=now,
    )
    signing_key = Ed25519PrivateKey.generate()
    yield session, binding, signing_key, now
    session.close()


def _issue(
    session: Session,
    binding: DeviceBinding,
    signing_key: Ed25519PrivateKey,
    now: datetime,
) -> TokenPair:
    return issue_token_session(
        session,
        device_binding_id=binding.id,
        signing_key=signing_key,
        issuer=ISSUER,
        audience=AUDIENCE,
        now=now,
    )


def test_issues_short_access_and_hashed_refresh_token(
    identity: tuple[Session, DeviceBinding, Ed25519PrivateKey, datetime],
) -> None:
    session, binding, signing_key, now = identity
    pair = _issue(session, binding, signing_key, now)
    stored = session.scalar(select(RefreshCredential))
    assert stored is not None
    assert pair.refresh_token.encode() not in stored.token_hash
    assert len(stored.token_hash) == 32

    claims = jwt.decode(
        pair.access_token,
        signing_key.public_key(),
        algorithms=["EdDSA"],
        issuer=ISSUER,
        audience=AUDIENCE,
    )
    assert claims["did"] == str(binding.id)
    assert claims["cnf"]["jkt"] == binding.public_key_thumbprint
    assert pair.access_expires_at == now + timedelta(minutes=10)


def test_refresh_rotation_invalidates_predecessor(
    identity: tuple[Session, DeviceBinding, Ed25519PrivateKey, datetime],
) -> None:
    session, binding, signing_key, now = identity
    original = _issue(session, binding, signing_key, now)
    rotated = rotate_refresh_token(
        session,
        refresh_token=original.refresh_token,
        signing_key=signing_key,
        issuer=ISSUER,
        audience=AUDIENCE,
        now=now + timedelta(minutes=1),
    )
    assert isinstance(rotated, TokenPair)
    assert rotated.refresh_token != original.refresh_token
    credentials = list(
        session.scalars(select(RefreshCredential).order_by(RefreshCredential.issued_at))
    )
    assert len(credentials) == 2
    assert credentials[0].used_at is not None
    assert credentials[1].used_at is None


def test_refresh_replay_revokes_entire_session_family(
    identity: tuple[Session, DeviceBinding, Ed25519PrivateKey, datetime],
) -> None:
    session, binding, signing_key, now = identity
    original = _issue(session, binding, signing_key, now)
    rotated = rotate_refresh_token(
        session,
        refresh_token=original.refresh_token,
        signing_key=signing_key,
        issuer=ISSUER,
        audience=AUDIENCE,
        now=now + timedelta(minutes=1),
    )
    assert isinstance(rotated, TokenPair)

    replay = rotate_refresh_token(
        session,
        refresh_token=original.refresh_token,
        signing_key=signing_key,
        issuer=ISSUER,
        audience=AUDIENCE,
        now=now + timedelta(minutes=2),
    )
    assert isinstance(replay, RefreshReplayDetected)
    app_session = session.get(AppSession, replay.session_id)
    assert app_session is not None
    assert app_session.revocation_reason == "refresh_replay"
    assert all(
        item.revoked_at is not None for item in session.scalars(select(RefreshCredential))
    )


def test_access_verification_rejects_revoked_session(
    identity: tuple[Session, DeviceBinding, Ed25519PrivateKey, datetime],
) -> None:
    session, binding, signing_key, now = identity
    pair = _issue(session, binding, signing_key, now)
    active = verify_access_token(
        session,
        access_token=pair.access_token,
        verification_key=signing_key.public_key(),
        issuer=ISSUER,
        audience=AUDIENCE,
        now=now,
    )
    revoke_app_session(session, app_session_id=active.id, now=now, reason="logout")

    with pytest.raises(InactiveSessionError):
        verify_access_token(
            session,
            access_token=pair.access_token,
            verification_key=signing_key.public_key(),
            issuer=ISSUER,
            audience=AUDIENCE,
            now=now,
        )


def test_device_replacement_revokes_prior_app_session(
    identity: tuple[Session, DeviceBinding, Ed25519PrivateKey, datetime],
) -> None:
    session, binding, signing_key, now = identity
    pair = _issue(session, binding, signing_key, now)
    replacement_time = now + timedelta(minutes=1)
    replace_active_device(
        session,
        user_id=binding.user_id,
        public_key=b"n" * 32,
        now=replacement_time,
    )

    app_session = session.scalar(select(AppSession))
    assert app_session is not None
    assert app_session.revoked_at is not None
    assert app_session.revocation_reason == "device_replaced"
    with pytest.raises(InactiveSessionError):
        rotate_refresh_token(
            session,
            refresh_token=pair.refresh_token,
            signing_key=signing_key,
            issuer=ISSUER,
            audience=AUDIENCE,
            now=replacement_time,
        )
