"""Telegram OIDC and Device Key authentication HTTP contracts."""

import base64
from datetime import UTC, datetime
from typing import Annotated
from uuid import UUID

import jwt
from fastapi import APIRouter, Depends, Header, HTTPException, Request, Response, status
from pydantic import BaseModel, Field

from sanovabase.api.auth_runtime import AuthRuntime
from sanovabase.identity.device_proof import (
    DeviceChallengeExpiredError,
    DeviceChallengeNotFoundError,
    DeviceChallengeReplayError,
    InvalidDeviceProofError,
    verify_and_bind_device,
)
from sanovabase.identity.device_service import DeviceKeyConflictError, revoke_device_binding
from sanovabase.identity.oidc_login import (
    LoginAttemptExpiredError,
    LoginAttemptMismatchError,
    LoginAttemptNotFoundError,
    LoginAttemptRateLimitError,
    LoginAttemptReplayError,
    complete_login_attempt,
    issue_login_attempt,
)
from sanovabase.identity.request_proof import (
    InvalidRequestProofError,
    RequestProofReplayError,
    verify_refresh_request_proof,
    verify_request_proof,
)
from sanovabase.identity.telegram_oidc import (
    InvalidTelegramIdentityError,
    TelegramIdentityConflictError,
)
from sanovabase.identity.telegram_oidc_client import TelegramOidcExchangeError
from sanovabase.identity.token_service import (
    InactiveSessionError,
    InvalidRefreshTokenError,
    RefreshReplayDetected,
    TokenPair,
    issue_token_session,
    revoke_app_session,
    rotate_refresh_token,
)

router = APIRouter(prefix="/v1/auth", tags=["authentication"])


class LoginAttemptRequest(BaseModel):
    redirect_uri: str = Field(min_length=1, max_length=2048)
    code_challenge: str = Field(min_length=43, max_length=43)


class LoginAttemptResponse(BaseModel):
    authorization_url: str
    state: str
    expires_at: datetime


class LoginExchangeRequest(BaseModel):
    state: str = Field(min_length=1, max_length=256)
    code: str = Field(min_length=1, max_length=4096)
    code_verifier: str = Field(min_length=43, max_length=128)
    redirect_uri: str = Field(min_length=1, max_length=2048)
    device_public_key: str = Field(min_length=1, max_length=128)


class DeviceChallengeResponse(BaseModel):
    challenge_id: UUID
    nonce: str
    expires_at: datetime
    telegram_user_id: int


class DeviceProofRequest(BaseModel):
    challenge_id: UUID
    nonce: str = Field(min_length=1, max_length=128)
    signature: str = Field(min_length=1, max_length=256)


class TokenPairResponse(BaseModel):
    access_token: str
    access_expires_at: datetime
    refresh_token: str
    refresh_expires_at: datetime
    token_type: str = Field(default="DPoP")


class RefreshRequest(BaseModel):
    refresh_token: str = Field(min_length=32, max_length=512)
    proof: str = Field(min_length=1, max_length=4096)


class LogoutRequest(BaseModel):
    proof: str = Field(min_length=1, max_length=4096)


class UnlinkRequest(BaseModel):
    proof: str = Field(min_length=1, max_length=4096)


def get_auth_runtime(request: Request) -> AuthRuntime:
    runtime = getattr(request.app.state, "auth_runtime", None)
    if not isinstance(runtime, AuthRuntime):
        raise HTTPException(
            status_code=status.HTTP_503_SERVICE_UNAVAILABLE,
            detail="authentication service is not configured",
        )
    return runtime


AuthDependency = Annotated[AuthRuntime, Depends(get_auth_runtime)]


@router.post("/telegram/attempts", response_model=LoginAttemptResponse)
def start_login(payload: LoginAttemptRequest, runtime: AuthDependency) -> LoginAttemptResponse:
    _require_allowed_redirect(runtime, payload.redirect_uri)
    now = datetime.now(UTC)
    try:
        with runtime.session_factory.begin() as session:
            issued = issue_login_attempt(
                session,
                client_id=runtime.oidc_client_id,
                redirect_uri=payload.redirect_uri,
                code_challenge=payload.code_challenge,
                now=now,
                max_per_minute=runtime.login_attempts_per_minute_limit,
            )
    except LoginAttemptRateLimitError as error:
        raise HTTPException(
            status_code=429,
            detail="login attempt capacity is temporarily full",
            headers={"Retry-After": "60"},
        ) from error
    return LoginAttemptResponse(
        authorization_url=issued.authorization_url,
        state=issued.state,
        expires_at=issued.expires_at,
    )


@router.post("/telegram/exchange", response_model=DeviceChallengeResponse)
async def exchange_login(
    payload: LoginExchangeRequest,
    runtime: AuthDependency,
) -> DeviceChallengeResponse:
    _require_allowed_redirect(runtime, payload.redirect_uri)
    public_key = _decode_base64url(payload.device_public_key, expected_length=32)
    try:
        with runtime.session_factory.begin() as session:
            completed = await complete_login_attempt(
                session,
                runtime.http,
                state=payload.state,
                code=payload.code,
                code_verifier=payload.code_verifier,
                redirect_uri=payload.redirect_uri,
                public_key=public_key,
                client_id=runtime.oidc_client_id,
                client_secret=runtime.oidc_client_secret,
                now=datetime.now(UTC),
            )
    except (LoginAttemptNotFoundError, LoginAttemptMismatchError) as error:
        raise HTTPException(status_code=400, detail=str(error)) from error
    except (LoginAttemptExpiredError, LoginAttemptReplayError) as error:
        raise HTTPException(status_code=409, detail=str(error)) from error
    except (
        TelegramOidcExchangeError,
        InvalidTelegramIdentityError,
        TelegramIdentityConflictError,
    ) as error:
        raise HTTPException(
            status_code=401,
            detail="Telegram identity verification failed",
        ) from error
    challenge = completed.device_challenge
    return DeviceChallengeResponse(
        challenge_id=challenge.id,
        nonce=_encode_base64url(challenge.nonce),
        expires_at=challenge.expires_at,
        telegram_user_id=completed.telegram_user_id,
    )


@router.post("/device/complete", response_model=TokenPairResponse)
def complete_device_proof(
    payload: DeviceProofRequest,
    runtime: AuthDependency,
) -> TokenPairResponse:
    nonce = _decode_base64url(payload.nonce, expected_length=32)
    signature = _decode_base64url(payload.signature, expected_length=64)
    try:
        with runtime.session_factory.begin() as session:
            binding = verify_and_bind_device(
                session,
                challenge_id=payload.challenge_id,
                nonce=nonce,
                signature=signature,
                now=datetime.now(UTC),
            )
            pair = issue_token_session(
                session,
                device_binding_id=binding.id,
                signing_key=runtime.signing_key,
                issuer=runtime.issuer,
                audience=runtime.audience,
                now=datetime.now(UTC),
            )
    except (DeviceChallengeNotFoundError, InvalidDeviceProofError) as error:
        raise HTTPException(status_code=400, detail="invalid device proof") from error
    except (DeviceChallengeExpiredError, DeviceChallengeReplayError) as error:
        raise HTTPException(status_code=409, detail=str(error)) from error
    except DeviceKeyConflictError as error:
        raise HTTPException(status_code=409, detail="device key is already registered") from error
    return _token_response(pair)


@router.post("/refresh", response_model=TokenPairResponse)
def refresh_session(payload: RefreshRequest, runtime: AuthDependency) -> TokenPairResponse:
    now = datetime.now(UTC)
    try:
        with runtime.session_factory.begin() as session:
            verify_refresh_request_proof(
                session,
                refresh_token=payload.refresh_token,
                proof_token=payload.proof,
                method="POST",
                target="/v1/auth/refresh",
                now=now,
            )
            result = rotate_refresh_token(
                session,
                refresh_token=payload.refresh_token,
                signing_key=runtime.signing_key,
                issuer=runtime.issuer,
                audience=runtime.audience,
                now=now,
            )
    except (
        InvalidRequestProofError,
        RequestProofReplayError,
        InvalidRefreshTokenError,
        InactiveSessionError,
    ) as error:
        raise HTTPException(status_code=401, detail="refresh authorization failed") from error
    if isinstance(result, RefreshReplayDetected):
        raise HTTPException(status_code=401, detail="refresh replay detected; session revoked")
    return _token_response(result)


@router.post("/logout", status_code=204)
def logout_session(
    payload: LogoutRequest,
    runtime: AuthDependency,
    authorization: Annotated[str | None, Header()] = None,
) -> Response:
    access_token = _dpop_access_token(authorization)
    now = datetime.now(UTC)
    try:
        with runtime.session_factory.begin() as session:
            app_session = verify_request_proof(
                session,
                access_token=access_token,
                proof_token=payload.proof,
                method="POST",
                target="/v1/auth/logout",
                access_verification_key=runtime.signing_key.public_key(),
                issuer=runtime.issuer,
                audience=runtime.audience,
                now=now,
            ).app_session
            revoke_app_session(
                session,
                app_session_id=app_session.id,
                now=now,
                reason="logout",
            )
    except (jwt.PyJWTError, InvalidRequestProofError, RequestProofReplayError) as error:
        raise HTTPException(status_code=401, detail="logout authorization failed") from error
    return Response(status_code=204)


@router.post("/unlink", status_code=204)
def unlink_device(
    payload: UnlinkRequest,
    runtime: AuthDependency,
    authorization: Annotated[str | None, Header()] = None,
) -> Response:
    """Revoke the bound device while retaining user billing history."""

    access_token = _dpop_access_token(authorization)
    now = datetime.now(UTC)
    try:
        with runtime.session_factory.begin() as session:
            app_session = verify_request_proof(
                session,
                access_token=access_token,
                proof_token=payload.proof,
                method="POST",
                target="/v1/auth/unlink",
                access_verification_key=runtime.signing_key.public_key(),
                issuer=runtime.issuer,
                audience=runtime.audience,
                now=now,
            ).app_session
            revoke_device_binding(
                session,
                device_binding_id=app_session.device_binding_id,
                now=now,
                reason="unlink",
            )
    except (jwt.PyJWTError, InvalidRequestProofError, RequestProofReplayError) as error:
        raise HTTPException(status_code=401, detail="unlink authorization failed") from error
    return Response(status_code=204)


def _require_allowed_redirect(runtime: AuthRuntime, redirect_uri: str) -> None:
    if redirect_uri not in runtime.allowed_redirect_uris:
        raise HTTPException(status_code=400, detail="redirect URI is not registered")


def _decode_base64url(value: str, *, expected_length: int) -> bytes:
    try:
        decoded = base64.b64decode(
            value + "=" * (-len(value) % 4),
            altchars=b"-_",
            validate=True,
        )
    except ValueError as error:
        raise HTTPException(status_code=422, detail="invalid base64url value") from error
    if len(decoded) != expected_length:
        raise HTTPException(status_code=422, detail="invalid decoded value length")
    return decoded


def _encode_base64url(value: bytes) -> str:
    return base64.urlsafe_b64encode(value).rstrip(b"=").decode()


def _token_response(pair: TokenPair) -> TokenPairResponse:
    return TokenPairResponse(
        access_token=pair.access_token,
        access_expires_at=pair.access_expires_at,
        refresh_token=pair.refresh_token,
        refresh_expires_at=pair.refresh_expires_at,
    )


def _dpop_access_token(authorization: str | None) -> str:
    if authorization is None:
        raise HTTPException(status_code=401, detail="DPoP authorization is required")
    scheme, separator, value = authorization.partition(" ")
    if separator != " " or scheme != "DPoP" or not value:
        raise HTTPException(status_code=401, detail="invalid authorization scheme")
    return value
