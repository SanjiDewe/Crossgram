import hashlib
from datetime import UTC, datetime, timedelta

import jwt
import pytest
from cryptography.hazmat.primitives.asymmetric import rsa
from jwt import InvalidAudienceError, InvalidIssuerError, InvalidSignatureError
from sqlalchemy import create_engine
from sqlalchemy.orm import Session

from sanovabase.db.base import Base
from sanovabase.identity.telegram_oidc import (
    TELEGRAM_OIDC_ISSUER,
    InvalidTelegramIdentityError,
    TelegramIdentityConflictError,
    VerifiedTelegramIdentity,
    resolve_verified_identity,
    verify_telegram_id_token,
)

CLIENT_ID = "123456789"
NONCE = "server-issued-nonce"


def make_token(
    private_key: rsa.RSAPrivateKey,
    *,
    issuer: str = TELEGRAM_OIDC_ISSUER,
    audience: str = CLIENT_ID,
    subject: object = "telegram-oidc-subject",
    telegram_user_id: object = 987654321,
    nonce: object = NONCE,
) -> str:
    now = datetime.now(UTC)
    return jwt.encode(
        {
            "iss": issuer,
            "aud": audience,
            "sub": subject,
            "id": telegram_user_id,
            "nonce": nonce,
            "iat": now,
            "exp": now + timedelta(minutes=5),
        },
        private_key,
        algorithm="RS256",
    )


def test_verifies_signature_issuer_audience_and_identity_claims() -> None:
    private_key = rsa.generate_private_key(public_exponent=65537, key_size=2048)

    identity = verify_telegram_id_token(
        make_token(private_key),
        public_key=private_key.public_key(),
        client_id=CLIENT_ID,
        expected_nonce_hash=hashlib.sha256(NONCE.encode()).digest(),
    )

    assert identity == VerifiedTelegramIdentity("telegram-oidc-subject", 987654321)


def test_normalizes_numeric_string_telegram_user_id() -> None:
    private_key = rsa.generate_private_key(public_exponent=65537, key_size=2048)

    identity = verify_telegram_id_token(
        make_token(private_key, telegram_user_id="987654321"),
        public_key=private_key.public_key(),
        client_id=CLIENT_ID,
        expected_nonce_hash=hashlib.sha256(NONCE.encode()).digest(),
    )

    assert identity == VerifiedTelegramIdentity("telegram-oidc-subject", 987654321)


@pytest.mark.parametrize(
    ("override", "error_type"),
    [
        ({"issuer": "https://attacker.invalid"}, InvalidIssuerError),
        ({"audience": "another-client"}, InvalidAudienceError),
        ({"subject": ""}, InvalidTelegramIdentityError),
        ({"telegram_user_id": True}, InvalidTelegramIdentityError),
        ({"telegram_user_id": "not-a-number"}, InvalidTelegramIdentityError),
        ({"telegram_user_id": "0"}, InvalidTelegramIdentityError),
        ({"telegram_user_id": -1}, InvalidTelegramIdentityError),
        ({"telegram_user_id": (1 << 63)}, InvalidTelegramIdentityError),
    ],
)
def test_rejects_invalid_trust_or_identity_claims(
    override: dict[str, object],
    error_type: type[Exception],
) -> None:
    private_key = rsa.generate_private_key(public_exponent=65537, key_size=2048)

    with pytest.raises(error_type):
        verify_telegram_id_token(
            make_token(private_key, **override),  # type: ignore[arg-type]
            public_key=private_key.public_key(),
            client_id=CLIENT_ID,
            expected_nonce_hash=hashlib.sha256(NONCE.encode()).digest(),
        )


def test_rejects_token_signed_by_another_key() -> None:
    trusted_key = rsa.generate_private_key(public_exponent=65537, key_size=2048)
    attacker_key = rsa.generate_private_key(public_exponent=65537, key_size=2048)

    with pytest.raises(InvalidSignatureError):
        verify_telegram_id_token(
            make_token(attacker_key),
            public_key=trusted_key.public_key(),
            client_id=CLIENT_ID,
            expected_nonce_hash=hashlib.sha256(NONCE.encode()).digest(),
        )


def test_rejects_wrong_nonce() -> None:
    private_key = rsa.generate_private_key(public_exponent=65537, key_size=2048)

    with pytest.raises(InvalidTelegramIdentityError, match="nonce"):
        verify_telegram_id_token(
            make_token(private_key),
            public_key=private_key.public_key(),
            client_id=CLIENT_ID,
            expected_nonce_hash=hashlib.sha256(b"different-login-attempt").digest(),
        )


def test_identity_mapping_is_idempotent_and_prevents_reassignment() -> None:
    engine = create_engine("sqlite+pysqlite:///:memory:")
    Base.metadata.create_all(engine)
    now = datetime.now(UTC)
    with Session(engine) as session:
        identity = VerifiedTelegramIdentity("stable-subject", 12345)
        first = resolve_verified_identity(session, identity=identity, now=now)
        repeated = resolve_verified_identity(session, identity=identity, now=now)
        assert repeated.id == first.id

        with pytest.raises(TelegramIdentityConflictError):
            resolve_verified_identity(
                session,
                identity=VerifiedTelegramIdentity("stable-subject", 99999),
                now=now,
            )
