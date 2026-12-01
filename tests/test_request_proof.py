import base64
import hashlib
from datetime import UTC, datetime, timedelta

import jwt
import pytest
from cryptography.hazmat.primitives.asymmetric.ed25519 import Ed25519PrivateKey
from sqlalchemy import create_engine, select
from sqlalchemy.orm import Session

from sanovabase.db.base import Base
from sanovabase.db.models import AccessProof, User
from sanovabase.identity.device_service import replace_active_device
from sanovabase.identity.request_proof import (
    InvalidRequestProofError,
    RequestProofReplayError,
    verify_request_proof,
)
from sanovabase.identity.token_service import TokenPair, issue_token_session

ISSUER = "https://api.sanovabase.example"
AUDIENCE = "sanovabase-client"
METHOD = "POST"
TARGET = "/v1/translation/requests"


@pytest.fixture
def proof_context() -> tuple[
    Session,
    Ed25519PrivateKey,
    Ed25519PrivateKey,
    TokenPair,
    datetime,
]:
    engine = create_engine("sqlite+pysqlite:///:memory:")
    Base.metadata.create_all(engine)
    session = Session(engine)
    now = datetime.now(UTC)
    device_key = Ed25519PrivateKey.generate()
    backend_key = Ed25519PrivateKey.generate()
    user = User(oidc_subject="proof-request-user", telegram_user_id=8080, created_at=now)
    session.add(user)
    session.flush()
    public_key = device_key.public_key().public_bytes_raw()
    binding = replace_active_device(session, user_id=user.id, public_key=public_key, now=now)
    pair = issue_token_session(
        session,
        device_binding_id=binding.id,
        signing_key=backend_key,
        issuer=ISSUER,
        audience=AUDIENCE,
        now=now,
    )
    yield session, device_key, backend_key, pair, now
    session.close()


def _proof(
    device_key: Ed25519PrivateKey,
    pair: TokenPair,
    now: datetime,
    *,
    jti: str = "unique-request-proof",
    method: str = METHOD,
    target: str = TARGET,
) -> str:
    token_hash = base64.urlsafe_b64encode(
        hashlib.sha256(pair.access_token.encode()).digest()
    ).rstrip(b"=").decode()
    access_claims = jwt.decode(pair.access_token, options={"verify_signature": False})
    return jwt.encode(
        {
            "iat": int(now.timestamp()),
            "jti": jti,
            "htm": method,
            "htu": target,
            "ath": token_hash,
            "sid": access_claims["sid"],
        },
        device_key,
        algorithm="EdDSA",
    )


def test_accepts_device_signed_request_and_stores_only_jti_hash(
    proof_context: tuple[
        Session,
        Ed25519PrivateKey,
        Ed25519PrivateKey,
        TokenPair,
        datetime,
    ],
) -> None:
    session, device_key, backend_key, pair, now = proof_context
    raw_jti = "unique-request-proof"
    accepted = verify_request_proof(
        session,
        access_token=pair.access_token,
        proof_token=_proof(device_key, pair, now, jti=raw_jti),
        method=METHOD,
        target=TARGET,
        access_verification_key=backend_key.public_key(),
        issuer=ISSUER,
        audience=AUDIENCE,
        now=now,
    )
    assert accepted.jti_hash == hashlib.sha256(raw_jti.encode()).digest()
    assert raw_jti.encode() not in accepted.jti_hash


def test_rejects_replayed_proof(
    proof_context: tuple[
        Session,
        Ed25519PrivateKey,
        Ed25519PrivateKey,
        TokenPair,
        datetime,
    ],
) -> None:
    session, device_key, backend_key, pair, now = proof_context
    proof = _proof(device_key, pair, now)
    arguments = {
        "access_token": pair.access_token,
        "proof_token": proof,
        "method": METHOD,
        "target": TARGET,
        "access_verification_key": backend_key.public_key(),
        "issuer": ISSUER,
        "audience": AUDIENCE,
        "now": now,
    }
    verify_request_proof(session, **arguments)
    with pytest.raises(RequestProofReplayError):
        verify_request_proof(session, **arguments)
    assert len(list(session.scalars(select(AccessProof)))) == 1


@pytest.mark.parametrize(
    ("method", "target", "later"),
    [
        ("GET", TARGET, timedelta(0)),
        (METHOD, "/v1/other", timedelta(0)),
        (METHOD, TARGET, timedelta(minutes=2)),
    ],
)
def test_rejects_wrong_request_binding_or_stale_proof(
    proof_context: tuple[
        Session,
        Ed25519PrivateKey,
        Ed25519PrivateKey,
        TokenPair,
        datetime,
    ],
    method: str,
    target: str,
    later: timedelta,
) -> None:
    session, device_key, backend_key, pair, now = proof_context
    with pytest.raises(InvalidRequestProofError):
        verify_request_proof(
            session,
            access_token=pair.access_token,
            proof_token=_proof(device_key, pair, now),
            method=method,
            target=target,
            access_verification_key=backend_key.public_key(),
            issuer=ISSUER,
            audience=AUDIENCE,
            now=now + later,
        )


def test_rejects_proof_signed_by_another_device(
    proof_context: tuple[
        Session,
        Ed25519PrivateKey,
        Ed25519PrivateKey,
        TokenPair,
        datetime,
    ],
) -> None:
    session, _, backend_key, pair, now = proof_context
    attacker = Ed25519PrivateKey.generate()
    with pytest.raises(InvalidRequestProofError):
        verify_request_proof(
            session,
            access_token=pair.access_token,
            proof_token=_proof(attacker, pair, now),
            method=METHOD,
            target=TARGET,
            access_verification_key=backend_key.public_key(),
            issuer=ISSUER,
            audience=AUDIENCE,
            now=now,
        )
