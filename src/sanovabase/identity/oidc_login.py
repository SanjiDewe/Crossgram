"""Single-use Telegram OIDC login-attempt orchestration."""

import base64
import hashlib
import re
import secrets
from dataclasses import dataclass
from datetime import datetime, timedelta
from urllib.parse import urlencode
from uuid import UUID

import httpx
from sqlalchemy import delete, func, select, text
from sqlalchemy.orm import Session

from sanovabase.db.models import OidcLoginAttempt
from sanovabase.identity.device_proof import IssuedDeviceChallenge, issue_device_challenge
from sanovabase.identity.telegram_oidc import resolve_verified_identity
from sanovabase.identity.telegram_oidc_client import exchange_telegram_authorization_code

AUTHORIZATION_URL = "https://oauth.telegram.org/auth"
_PKCE_CHALLENGE = re.compile(r"^[A-Za-z0-9_-]{43}$")
_PKCE_VERIFIER = re.compile(r"^[A-Za-z0-9._~-]{43,128}$")


class LoginAttemptNotFoundError(LookupError):
    pass


class LoginAttemptExpiredError(RuntimeError):
    pass


class LoginAttemptReplayError(RuntimeError):
    pass


class LoginAttemptMismatchError(RuntimeError):
    pass


class LoginAttemptRateLimitError(RuntimeError):
    pass


_ISSUANCE_LOCK_KEY = 7_483_091_240_007


@dataclass(frozen=True, slots=True)
class IssuedLoginAttempt:
    authorization_url: str
    state: str
    expires_at: datetime


@dataclass(frozen=True, slots=True)
class CompletedLoginAttempt:
    user_id: UUID
    telegram_user_id: int
    device_challenge: IssuedDeviceChallenge


def issue_login_attempt(
    session: Session,
    *,
    client_id: str,
    redirect_uri: str,
    code_challenge: str,
    now: datetime,
    ttl: timedelta = timedelta(minutes=10),
    max_per_minute: int = 60,
) -> IssuedLoginAttempt:
    """Persist hashed anti-replay values and build Telegram's authorization URL."""

    if not client_id:
        raise ValueError("OIDC client ID must not be empty")
    if not redirect_uri:
        raise ValueError("redirect URI must not be empty")
    if not _PKCE_CHALLENGE.fullmatch(code_challenge):
        raise ValueError("PKCE S256 challenge must be 43 base64url characters")
    if ttl <= timedelta(0):
        raise ValueError("login-attempt ttl must be positive")
    if max_per_minute <= 0:
        raise ValueError("login-attempt rate limit must be positive")

    # Serialize admission across app workers before counting. SQLite's DELETE
    # acquires its write lock; PostgreSQL needs an explicit transaction lock.
    if session.get_bind().dialect.name == "postgresql":
        session.execute(
            text("SELECT pg_advisory_xact_lock(:lock_key)"),
            {"lock_key": _ISSUANCE_LOCK_KEY},
        )
    session.execute(delete(OidcLoginAttempt).where(OidcLoginAttempt.expires_at <= now))
    recent_attempts = session.scalar(
        select(func.count(OidcLoginAttempt.id)).where(
            OidcLoginAttempt.created_at > now - timedelta(minutes=1)
        )
    )
    if recent_attempts is not None and recent_attempts >= max_per_minute:
        raise LoginAttemptRateLimitError("login attempt capacity is temporarily full")

    state = secrets.token_urlsafe(32)
    nonce = secrets.token_urlsafe(32)
    attempt = OidcLoginAttempt(
        state_hash=_hash_text(state),
        nonce_hash=_hash_text(nonce),
        code_challenge=code_challenge,
        redirect_uri=redirect_uri,
        created_at=now,
        expires_at=now + ttl,
        consumed_at=None,
    )
    session.add(attempt)
    session.flush()
    query = urlencode(
        {
            "client_id": client_id,
            "redirect_uri": redirect_uri,
            "response_type": "code",
            "scope": "openid profile",
            "state": state,
            "nonce": nonce,
            "code_challenge": code_challenge,
            "code_challenge_method": "S256",
        }
    )
    return IssuedLoginAttempt(
        authorization_url=f"{AUTHORIZATION_URL}?{query}",
        state=state,
        expires_at=attempt.expires_at,
    )


async def complete_login_attempt(
    session: Session,
    http: httpx.AsyncClient,
    *,
    state: str,
    code: str,
    code_verifier: str,
    redirect_uri: str,
    public_key: bytes,
    client_id: str,
    client_secret: str,
    now: datetime,
) -> CompletedLoginAttempt:
    """Verify one login attempt, resolve identity, then issue device proof."""

    attempt = session.scalar(
        select(OidcLoginAttempt)
        .where(OidcLoginAttempt.state_hash == _hash_text(state))
        .with_for_update()
    )
    if attempt is None:
        raise LoginAttemptNotFoundError("unknown OIDC state")
    if attempt.consumed_at is not None:
        raise LoginAttemptReplayError("OIDC state was already consumed")
    if _is_expired(attempt.expires_at, now):
        raise LoginAttemptExpiredError("OIDC login attempt expired")
    if not secrets.compare_digest(attempt.redirect_uri, redirect_uri):
        raise LoginAttemptMismatchError("redirect URI does not match login attempt")
    if not _PKCE_VERIFIER.fullmatch(code_verifier):
        raise LoginAttemptMismatchError("PKCE verifier is invalid")
    if not secrets.compare_digest(attempt.code_challenge, _s256_challenge(code_verifier)):
        raise LoginAttemptMismatchError("PKCE verifier does not match login attempt")

    tokens = await exchange_telegram_authorization_code(
        http,
        code=code,
        code_verifier=code_verifier,
        redirect_uri=redirect_uri,
        client_id=client_id,
        client_secret=client_secret,
        expected_nonce_hash=attempt.nonce_hash,
    )
    user = resolve_verified_identity(session, identity=tokens.identity, now=now)
    device_challenge = issue_device_challenge(
        session,
        user_id=user.id,
        public_key=public_key,
        now=now,
    )
    attempt.consumed_at = now
    session.flush()
    return CompletedLoginAttempt(
        user_id=user.id,
        telegram_user_id=user.telegram_user_id,
        device_challenge=device_challenge,
    )


def _hash_text(value: str) -> bytes:
    return hashlib.sha256(value.encode()).digest()


def _s256_challenge(verifier: str) -> str:
    digest = hashlib.sha256(verifier.encode()).digest()
    return base64.urlsafe_b64encode(digest).rstrip(b"=").decode()


def _is_expired(expires_at: datetime, now: datetime) -> bool:
    if expires_at.tzinfo is None and now.tzinfo is not None:
        now = now.replace(tzinfo=None)
    return now >= expires_at
