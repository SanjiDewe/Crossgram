"""Per-request proof-of-possession for device-bound access tokens."""

import base64
import hashlib
import secrets
from datetime import datetime, timedelta

import jwt
from cryptography.hazmat.primitives.asymmetric.ed25519 import Ed25519PublicKey
from sqlalchemy import select
from sqlalchemy.exc import IntegrityError
from sqlalchemy.orm import Session

from sanovabase.db.models import AccessProof, AppSession, DeviceBinding, RefreshCredential
from sanovabase.identity.token_service import verify_access_token


class InvalidRequestProofError(RuntimeError):
    pass


class RequestProofReplayError(RuntimeError):
    pass


def verify_request_proof(
    session: Session,
    *,
    access_token: str,
    proof_token: str,
    method: str,
    target: str,
    access_verification_key: Ed25519PublicKey,
    issuer: str,
    audience: str,
    now: datetime,
    clock_skew: timedelta = timedelta(seconds=60),
) -> AccessProof:
    """Verify request binding and persist a hashed JTI replay marker."""

    if clock_skew <= timedelta(0):
        raise ValueError("clock skew must be positive")
    app_session = verify_access_token(
        session,
        access_token=access_token,
        verification_key=access_verification_key,
        issuer=issuer,
        audience=audience,
        now=now,
    )
    binding = session.get(DeviceBinding, app_session.device_binding_id)
    if binding is None or binding.revoked_at is not None:
        raise InvalidRequestProofError("device binding is inactive")
    try:
        claims = jwt.decode(
            proof_token,
            key=Ed25519PublicKey.from_public_bytes(binding.public_key),
            algorithms=["EdDSA"],
            options={
                "require": ["iat", "jti", "htm", "htu", "ath", "sid"],
                "verify_aud": False,
                "verify_exp": False,
            },
        )
    except (jwt.PyJWTError, ValueError) as error:
        raise InvalidRequestProofError("request proof signature or claims are invalid") from error

    issued_at = claims.get("iat")
    jti = claims.get("jti")
    if not isinstance(issued_at, int) or isinstance(issued_at, bool):
        raise InvalidRequestProofError("request proof iat is invalid")
    if not isinstance(jti, str) or not jti:
        raise InvalidRequestProofError("request proof jti is invalid")
    now_seconds = int(now.timestamp())
    skew_seconds = int(clock_skew.total_seconds())
    if abs(now_seconds - issued_at) > skew_seconds:
        raise InvalidRequestProofError("request proof is outside the accepted time window")
    expected = {
        "htm": method.upper(),
        "htu": target,
        "ath": _access_token_hash(access_token),
        "sid": str(app_session.id),
    }
    for claim, value in expected.items():
        actual = claims.get(claim)
        if not isinstance(actual, str) or not secrets.compare_digest(actual, value):
            raise InvalidRequestProofError(f"request proof {claim} binding is invalid")

    jti_hash = hashlib.sha256(jti.encode()).digest()
    replay = session.scalar(
        select(AccessProof).where(
            AccessProof.app_session_id == app_session.id,
            AccessProof.jti_hash == jti_hash,
        )
    )
    if replay is not None:
        raise RequestProofReplayError("request proof was already used")
    accepted = AccessProof(
        app_session_id=app_session.id,
        jti_hash=jti_hash,
        accepted_at=now,
    )
    try:
        with session.begin_nested():
            session.add(accepted)
            session.flush()
    except IntegrityError as error:
        raise RequestProofReplayError("request proof was already used") from error
    return accepted


def verify_refresh_request_proof(
    session: Session,
    *,
    refresh_token: str,
    proof_token: str,
    method: str,
    target: str,
    now: datetime,
    clock_skew: timedelta = timedelta(seconds=60),
) -> AppSession:
    """Require the bound Device Key before a refresh credential may be rotated."""

    if clock_skew <= timedelta(0):
        raise ValueError("clock skew must be positive")
    refresh_hash = hashlib.sha256(refresh_token.encode()).digest()
    credential = session.scalar(
        select(RefreshCredential).where(RefreshCredential.token_hash == refresh_hash)
    )
    if credential is None:
        raise InvalidRequestProofError("refresh credential is unknown")
    app_session = session.get(AppSession, credential.app_session_id)
    if app_session is None or app_session.revoked_at is not None:
        raise InvalidRequestProofError("refresh session is inactive")
    binding = session.get(DeviceBinding, app_session.device_binding_id)
    if binding is None or binding.revoked_at is not None:
        raise InvalidRequestProofError("device binding is inactive")
    try:
        claims = jwt.decode(
            proof_token,
            key=Ed25519PublicKey.from_public_bytes(binding.public_key),
            algorithms=["EdDSA"],
            options={
                "require": ["iat", "jti", "htm", "htu", "rth", "sid"],
                "verify_aud": False,
                "verify_exp": False,
            },
        )
    except (jwt.PyJWTError, ValueError) as error:
        raise InvalidRequestProofError("refresh proof signature or claims are invalid") from error
    _validate_time_and_request_claims(
        claims,
        expected={
            "htm": method.upper(),
            "htu": target,
            "rth": _base64url_hash(refresh_token),
            "sid": str(app_session.id),
        },
        now=now,
        clock_skew=clock_skew,
    )
    _accept_jti(
        session,
        app_session=app_session,
        jti=claims["jti"],
        now=now,
    )
    return app_session


def _access_token_hash(access_token: str) -> str:
    return _base64url_hash(access_token)


def _base64url_hash(value: str) -> str:
    digest = hashlib.sha256(value.encode()).digest()
    return base64.urlsafe_b64encode(digest).rstrip(b"=").decode()


def _validate_time_and_request_claims(
    claims: dict[str, object],
    *,
    expected: dict[str, str],
    now: datetime,
    clock_skew: timedelta,
) -> None:
    issued_at = claims.get("iat")
    jti = claims.get("jti")
    if not isinstance(issued_at, int) or isinstance(issued_at, bool):
        raise InvalidRequestProofError("request proof iat is invalid")
    if not isinstance(jti, str) or not jti:
        raise InvalidRequestProofError("request proof jti is invalid")
    if abs(int(now.timestamp()) - issued_at) > int(clock_skew.total_seconds()):
        raise InvalidRequestProofError("request proof is outside the accepted time window")
    for claim, value in expected.items():
        actual = claims.get(claim)
        if not isinstance(actual, str) or not secrets.compare_digest(actual, value):
            raise InvalidRequestProofError(f"request proof {claim} binding is invalid")


def _accept_jti(
    session: Session,
    *,
    app_session: AppSession,
    jti: object,
    now: datetime,
) -> AccessProof:
    if not isinstance(jti, str) or not jti:
        raise InvalidRequestProofError("request proof jti is invalid")
    jti_hash = hashlib.sha256(jti.encode()).digest()
    replay = session.scalar(
        select(AccessProof).where(
            AccessProof.app_session_id == app_session.id,
            AccessProof.jti_hash == jti_hash,
        )
    )
    if replay is not None:
        raise RequestProofReplayError("request proof was already used")
    accepted = AccessProof(
        app_session_id=app_session.id,
        jti_hash=jti_hash,
        accepted_at=now,
    )
    try:
        with session.begin_nested():
            session.add(accepted)
            session.flush()
    except IntegrityError as error:
        raise RequestProofReplayError("request proof was already used") from error
    return accepted
