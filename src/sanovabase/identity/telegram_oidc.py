"""Strict verification and persistence mapping for Telegram OIDC identities."""

import hashlib
import re
import secrets
from dataclasses import dataclass
from datetime import datetime

import jwt
from cryptography.hazmat.primitives.asymmetric.rsa import RSAPublicKey
from sqlalchemy import or_, select
from sqlalchemy.orm import Session

from sanovabase.db.models import User

TELEGRAM_OIDC_ISSUER = "https://oauth.telegram.org"
_TELEGRAM_USER_ID_STRING = re.compile(r"^[0-9]+$")
_MAX_BIGINT = (1 << 63) - 1


class InvalidTelegramIdentityError(ValueError):
    """The token is valid structurally but does not identify a usable account."""


class TelegramIdentityConflictError(RuntimeError):
    """An immutable OIDC subject or numeric Telegram identity changed."""


@dataclass(frozen=True, slots=True)
class VerifiedTelegramIdentity:
    subject: str
    telegram_user_id: int


def verify_telegram_id_token(
    token: str,
    *,
    public_key: RSAPublicKey,
    client_id: str,
    expected_nonce_hash: bytes,
) -> VerifiedTelegramIdentity:
    """Verify a Telegram RS256 ID token and return its stable identity claims."""

    claims = jwt.decode(
        token,
        key=public_key,
        algorithms=["RS256"],
        audience=client_id,
        issuer=TELEGRAM_OIDC_ISSUER,
        options={"require": ["exp", "iat", "iss", "aud", "sub", "id", "nonce"]},
    )
    nonce = claims.get("nonce")
    if not isinstance(nonce, str) or not secrets.compare_digest(
        hashlib.sha256(nonce.encode()).digest(),
        expected_nonce_hash,
    ):
        raise InvalidTelegramIdentityError("OIDC nonce does not match login attempt")
    subject = claims.get("sub")
    telegram_user_id = claims.get("id")
    if not isinstance(subject, str) or not subject.strip():
        raise InvalidTelegramIdentityError("OIDC subject must be a non-empty string")
    if isinstance(telegram_user_id, str) and _TELEGRAM_USER_ID_STRING.fullmatch(
        telegram_user_id
    ):
        telegram_user_id = int(telegram_user_id)
    if (
        not isinstance(telegram_user_id, int)
        or isinstance(telegram_user_id, bool)
        or not 0 < telegram_user_id <= _MAX_BIGINT
    ):
        raise InvalidTelegramIdentityError(
            "Telegram user ID must be a positive 64-bit integer"
        )
    return VerifiedTelegramIdentity(
        subject=subject,
        telegram_user_id=telegram_user_id,
    )


def resolve_verified_identity(
    session: Session,
    *,
    identity: VerifiedTelegramIdentity,
    now: datetime,
) -> User:
    """Resolve or create a user without allowing subject/ID account reassignment."""

    matches = list(
        session.scalars(
            select(User)
            .where(
                or_(
                    User.oidc_subject == identity.subject,
                    User.telegram_user_id == identity.telegram_user_id,
                )
            )
            .with_for_update()
        )
    )
    if matches:
        if len(matches) != 1:
            raise TelegramIdentityConflictError(
                "OIDC subject and Telegram ID map to different users"
            )
        user = matches[0]
        if (
            user.oidc_subject != identity.subject
            or user.telegram_user_id != identity.telegram_user_id
        ):
            raise TelegramIdentityConflictError("verified Telegram identity cannot be reassigned")
        return user

    user = User(
        oidc_subject=identity.subject,
        telegram_user_id=identity.telegram_user_id,
        created_at=now,
    )
    session.add(user)
    session.flush()
    return user
