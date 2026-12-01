"""Device-bound internal access and rotating refresh-token lifecycle."""

import hashlib
import secrets
from dataclasses import dataclass
from datetime import datetime, timedelta
from uuid import UUID

import jwt
from cryptography.hazmat.primitives.asymmetric.ed25519 import (
    Ed25519PrivateKey,
    Ed25519PublicKey,
)
from sqlalchemy import select
from sqlalchemy.orm import Session

from sanovabase.db.models import AppSession, DeviceBinding, RefreshCredential


class InvalidRefreshTokenError(RuntimeError):
    pass


class InactiveSessionError(RuntimeError):
    pass


@dataclass(frozen=True, slots=True)
class TokenPair:
    access_token: str
    access_expires_at: datetime
    refresh_token: str
    refresh_expires_at: datetime


@dataclass(frozen=True, slots=True)
class RefreshReplayDetected:
    session_id: UUID


def issue_token_session(
    session: Session,
    *,
    device_binding_id: UUID,
    signing_key: Ed25519PrivateKey,
    issuer: str,
    audience: str,
    now: datetime,
    access_ttl: timedelta = timedelta(minutes=10),
    refresh_ttl: timedelta = timedelta(days=30),
) -> TokenPair:
    binding = session.scalar(
        select(DeviceBinding)
        .where(DeviceBinding.id == device_binding_id)
        .with_for_update()
    )
    if binding is None or binding.revoked_at is not None:
        raise InactiveSessionError("device binding is not active")
    _validate_ttls(access_ttl, refresh_ttl)

    existing_sessions = session.scalars(
        select(AppSession)
        .where(AppSession.user_id == binding.user_id, AppSession.revoked_at.is_(None))
        .with_for_update()
    )
    for existing in existing_sessions:
        _revoke_family(session, app_session=existing, now=now, reason="session_replaced")

    app_session = AppSession(
        user_id=binding.user_id,
        device_binding_id=binding.id,
        created_at=now,
        expires_at=now + refresh_ttl,
        revoked_at=None,
        revocation_reason=None,
    )
    session.add(app_session)
    session.flush()
    return _mint_pair(
        session,
        app_session=app_session,
        binding=binding,
        signing_key=signing_key,
        issuer=issuer,
        audience=audience,
        now=now,
        access_ttl=access_ttl,
        refresh_ttl=refresh_ttl,
    )


def rotate_refresh_token(
    session: Session,
    *,
    refresh_token: str,
    signing_key: Ed25519PrivateKey,
    issuer: str,
    audience: str,
    now: datetime,
    access_ttl: timedelta = timedelta(minutes=10),
) -> TokenPair | RefreshReplayDetected:
    credential = session.scalar(
        select(RefreshCredential)
        .where(RefreshCredential.token_hash == _token_hash(refresh_token))
        .with_for_update()
    )
    if credential is None:
        raise InvalidRefreshTokenError("refresh token is unknown")
    app_session = session.scalar(
        select(AppSession)
        .where(AppSession.id == credential.app_session_id)
        .with_for_update()
    )
    if app_session is None:
        raise InvalidRefreshTokenError("refresh token session is missing")

    if credential.used_at is not None or credential.revoked_at is not None:
        _revoke_family(session, app_session=app_session, now=now, reason="refresh_replay")
        session.flush()
        return RefreshReplayDetected(session_id=app_session.id)
    binding = session.get(DeviceBinding, app_session.device_binding_id)
    if (
        app_session.revoked_at is not None
        or _expired(app_session.expires_at, now)
        or _expired(credential.expires_at, now)
        or binding is None
        or binding.revoked_at is not None
    ):
        raise InactiveSessionError("refresh session is inactive")

    credential.used_at = now
    remaining_ttl = _as_aware(app_session.expires_at, now) - now
    pair = _mint_pair(
        session,
        app_session=app_session,
        binding=binding,
        signing_key=signing_key,
        issuer=issuer,
        audience=audience,
        now=now,
        access_ttl=access_ttl,
        refresh_ttl=remaining_ttl,
    )
    session.flush()
    return pair


def revoke_app_session(
    session: Session,
    *,
    app_session_id: UUID,
    now: datetime,
    reason: str = "logout",
) -> None:
    app_session = session.scalar(
        select(AppSession).where(AppSession.id == app_session_id).with_for_update()
    )
    if app_session is None:
        return
    _revoke_family(session, app_session=app_session, now=now, reason=reason)
    session.flush()


def verify_access_token(
    session: Session,
    *,
    access_token: str,
    verification_key: Ed25519PublicKey,
    issuer: str,
    audience: str,
    now: datetime,
) -> AppSession:
    claims = jwt.decode(
        access_token,
        key=verification_key,
        algorithms=["EdDSA"],
        issuer=issuer,
        audience=audience,
        options={"require": ["exp", "iat", "iss", "aud", "sub", "sid", "did", "cnf"]},
    )
    try:
        app_session_id = UUID(str(claims["sid"]))
        claimed_device_id = UUID(str(claims["did"]))
    except (TypeError, ValueError) as error:
        raise InactiveSessionError("access token identifiers are invalid") from error
    app_session = session.get(AppSession, app_session_id)
    if app_session is None or app_session.revoked_at is not None:
        raise InactiveSessionError("access session is inactive")
    binding = session.get(DeviceBinding, app_session.device_binding_id)
    confirmation = claims.get("cnf")
    if (
        _expired(app_session.expires_at, now)
        or binding is None
        or binding.revoked_at is not None
        or str(app_session.user_id) != claims.get("sub")
        or binding.id != claimed_device_id
        or not isinstance(confirmation, dict)
        or confirmation.get("jkt") != binding.public_key_thumbprint
    ):
        raise InactiveSessionError("access token binding is invalid")
    return app_session


def _mint_pair(
    session: Session,
    *,
    app_session: AppSession,
    binding: DeviceBinding,
    signing_key: Ed25519PrivateKey,
    issuer: str,
    audience: str,
    now: datetime,
    access_ttl: timedelta,
    refresh_ttl: timedelta,
) -> TokenPair:
    access_expires_at = min(now + access_ttl, _as_aware(app_session.expires_at, now))
    refresh_expires_at = min(now + refresh_ttl, _as_aware(app_session.expires_at, now))
    refresh_token = secrets.token_urlsafe(48)
    session.add(
        RefreshCredential(
            app_session_id=app_session.id,
            token_hash=_token_hash(refresh_token),
            issued_at=now,
            expires_at=refresh_expires_at,
            used_at=None,
            revoked_at=None,
        )
    )
    access_token = jwt.encode(
        {
            "iss": issuer,
            "aud": audience,
            "sub": str(app_session.user_id),
            "sid": str(app_session.id),
            "did": str(binding.id),
            "cnf": {"jkt": binding.public_key_thumbprint},
            "jti": secrets.token_urlsafe(16),
            "iat": now,
            "exp": access_expires_at,
        },
        signing_key,
        algorithm="EdDSA",
    )
    session.flush()
    return TokenPair(
        access_token=access_token,
        access_expires_at=access_expires_at,
        refresh_token=refresh_token,
        refresh_expires_at=refresh_expires_at,
    )


def _revoke_family(
    session: Session,
    *,
    app_session: AppSession,
    now: datetime,
    reason: str,
) -> None:
    if app_session.revoked_at is None:
        app_session.revoked_at = now
        app_session.revocation_reason = reason
    credentials = session.scalars(
        select(RefreshCredential)
        .where(RefreshCredential.app_session_id == app_session.id)
        .with_for_update()
    )
    for credential in credentials:
        if credential.revoked_at is None:
            credential.revoked_at = now


def _token_hash(token: str) -> bytes:
    if not token:
        raise InvalidRefreshTokenError("refresh token is empty")
    return hashlib.sha256(token.encode()).digest()


def _validate_ttls(access_ttl: timedelta, refresh_ttl: timedelta) -> None:
    if access_ttl <= timedelta(0) or refresh_ttl <= timedelta(0):
        raise ValueError("token ttl must be positive")
    if access_ttl >= refresh_ttl:
        raise ValueError("access token ttl must be shorter than refresh ttl")


def _expired(value: datetime, now: datetime) -> bool:
    return now >= _as_aware(value, now)


def _as_aware(value: datetime, now: datetime) -> datetime:
    if value.tzinfo is None and now.tzinfo is not None:
        return value.replace(tzinfo=now.tzinfo)
    return value
