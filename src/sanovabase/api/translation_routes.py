"""Protected transient translation endpoint."""

from datetime import UTC, datetime
from typing import Annotated

import jwt
from fastapi import APIRouter, Header, HTTPException, Path
from pydantic import BaseModel, Field
from sqlalchemy import select

from sanovabase.ai.admission import AiAdmissionTimeoutError, AiBackpressureError
from sanovabase.ai.contracts import TranslationProviderError, TranslationRequest
from sanovabase.ai.translation_service import (
    DuplicateTranslationRequestError,
    ProviderUsageMismatchError,
    TranslationCancelledError,
    TranslationRequestNotFoundError,
    get_translation_request_status,
    request_translation_cancellation,
    translate_with_quota,
)
from sanovabase.api.auth_routes import AuthDependency
from sanovabase.db.models import UsageReservation
from sanovabase.identity.request_proof import (
    InvalidRequestProofError,
    RequestProofReplayError,
    verify_request_proof,
)
from sanovabase.subscription.free_trial_service import (
    FREE_TRIAL_PLAN_CODE,
    FreeTrialRequestLimitExceededError,
    FreeTrialUnavailableError,
    resolve_ai_entitlement,
)
from sanovabase.subscription.quota_service import (
    InsufficientQuotaError,
    QuotaBalanceNotFoundError,
    ReservationConflictError,
    TrialDailyRequestLimitExceededError,
)

router = APIRouter(prefix="/v1/translation", tags=["translation"])


class TranslationApiRequest(BaseModel):
    request_key: str = Field(min_length=1, max_length=128)
    source_text: str = Field(min_length=1, max_length=4000)
    target_language: str = Field(min_length=1, max_length=128)
    source_language: str = Field(default="auto", min_length=1, max_length=128)
    proof: str = Field(min_length=1, max_length=4096)


class TranslationApiResponse(BaseModel):
    request_key: str
    translated_text: str
    source_characters: int


class TranslationCancellationRequest(BaseModel):
    proof: str = Field(min_length=1, max_length=4096)


class TranslationCancellationResponse(BaseModel):
    request_key: str
    status: str


class TranslationStatusResponse(BaseModel):
    request_key: str
    status: str
    reserved_characters: int
    settled_characters: int | None
    created_at: datetime
    finalized_at: datetime | None


@router.post("/requests", response_model=TranslationApiResponse)
async def translate(
    payload: TranslationApiRequest,
    runtime: AuthDependency,
    authorization: Annotated[str | None, Header()] = None,
) -> TranslationApiResponse:
    provider = runtime.translation_provider
    if provider is None:
        raise HTTPException(status_code=503, detail="translation provider is not configured")
    access_token = _dpop_access_token(authorization)
    now = datetime.now(UTC)
    try:
        with runtime.session_factory.begin() as session:
            proof = verify_request_proof(
                session,
                access_token=access_token,
                proof_token=payload.proof,
                method="POST",
                target="/v1/translation/requests",
                access_verification_key=runtime.signing_key.public_key(),
                issuer=runtime.issuer,
                audience=runtime.audience,
                now=now,
            )
            user_id = proof.app_session.user_id
    except (jwt.PyJWTError, InvalidRequestProofError, RequestProofReplayError) as error:
        raise HTTPException(status_code=401, detail="translation authorization failed") from error

    request = TranslationRequest(
        source_text=payload.source_text,
        source_language=payload.source_language,
        target_language=payload.target_language,
    )
    try:
        async with runtime.ai_admission.slot(user_id):
            now = datetime.now(UTC)
            with runtime.session_factory.begin() as session:
                subscription = resolve_ai_entitlement(
                    session,
                    user_id=user_id,
                    request_kind="text",
                    request_units=len(payload.source_text),
                    now=now,
                )
            result = await translate_with_quota(
                runtime.session_factory,
                provider,
                request_key=payload.request_key,
                subscription_id=subscription.id,
                request=request,
                clock=lambda: datetime.now(UTC),
                daily_request_kind=(
                    "text" if subscription.plan_code == FREE_TRIAL_PLAN_CODE else None
                ),
            )
    except (AiBackpressureError, AiAdmissionTimeoutError) as error:
        raise HTTPException(status_code=429, detail="AI capacity is temporarily busy") from error
    except TrialDailyRequestLimitExceededError as error:
        raise HTTPException(
            status_code=429, detail="free trial daily request limit reached"
        ) from error
    except FreeTrialRequestLimitExceededError as error:
        raise HTTPException(status_code=422, detail="free trial request limit exceeded") from error
    except FreeTrialUnavailableError as error:
        raise HTTPException(status_code=403, detail="free trial is unavailable") from error
    except (InsufficientQuotaError, QuotaBalanceNotFoundError) as error:
        raise HTTPException(status_code=402, detail="insufficient translation quota") from error
    except (DuplicateTranslationRequestError, ReservationConflictError) as error:
        raise HTTPException(status_code=409, detail=str(error)) from error
    except TranslationProviderError as error:
        raise HTTPException(status_code=502, detail="translation provider failed") from error
    except ProviderUsageMismatchError as error:
        raise HTTPException(status_code=502, detail="provider usage evidence is invalid") from error
    except TranslationCancelledError as error:
        raise HTTPException(status_code=409, detail="translation request was cancelled") from error

    return TranslationApiResponse(
        request_key=payload.request_key,
        translated_text=result.translated_text,
        source_characters=result.usage.source_characters,
    )


@router.post(
    "/requests/{request_key}/cancel",
    response_model=TranslationCancellationResponse,
)
def cancel_translation(
    request_key: str,
    payload: TranslationCancellationRequest,
    runtime: AuthDependency,
    authorization: Annotated[str | None, Header()] = None,
) -> TranslationCancellationResponse:
    access_token = _dpop_access_token(authorization)
    now = datetime.now(UTC)
    target = f"/v1/translation/requests/{request_key}/cancel"
    try:
        with runtime.session_factory.begin() as session:
            proof = verify_request_proof(
                session,
                access_token=access_token,
                proof_token=payload.proof,
                method="POST",
                target=target,
                access_verification_key=runtime.signing_key.public_key(),
                issuer=runtime.issuer,
                audience=runtime.audience,
                now=now,
            )
            ai_request = request_translation_cancellation(
                session,
                request_key=request_key,
                user_id=proof.app_session.user_id,
                now=now,
            )
    except (jwt.PyJWTError, InvalidRequestProofError, RequestProofReplayError) as error:
        raise HTTPException(status_code=401, detail="cancellation authorization failed") from error
    except TranslationRequestNotFoundError as error:
        raise HTTPException(status_code=404, detail="translation request not found") from error
    return TranslationCancellationResponse(
        request_key=request_key,
        status=ai_request.status,
    )


@router.get(
    "/requests/{request_key}",
    response_model=TranslationStatusResponse,
)
def translation_status(
    runtime: AuthDependency,
    request_key: Annotated[str, Path(min_length=1, max_length=128)],
    authorization: Annotated[str | None, Header()] = None,
    dpop: Annotated[str | None, Header(alias="DPoP")] = None,
) -> TranslationStatusResponse:
    access_token = _dpop_access_token(authorization)
    if dpop is None:
        raise HTTPException(status_code=401, detail="DPoP proof is required")
    now = datetime.now(UTC)
    target = f"/v1/translation/requests/{request_key}"
    try:
        with runtime.session_factory.begin() as session:
            proof = verify_request_proof(
                session,
                access_token=access_token,
                proof_token=dpop,
                method="GET",
                target=target,
                access_verification_key=runtime.signing_key.public_key(),
                issuer=runtime.issuer,
                audience=runtime.audience,
                now=now,
            )
            ai_request = get_translation_request_status(
                session,
                request_key=request_key,
                user_id=proof.app_session.user_id,
            )
            reservation = session.scalar(
                select(UsageReservation).where(UsageReservation.request_key == request_key)
            )
            if reservation is None:
                raise TranslationRequestNotFoundError(request_key)
            response = TranslationStatusResponse(
                request_key=request_key,
                status=ai_request.status,
                reserved_characters=reservation.reserved_units,
                settled_characters=reservation.settled_units,
                created_at=ai_request.created_at,
                finalized_at=ai_request.finalized_at,
            )
    except (jwt.PyJWTError, InvalidRequestProofError, RequestProofReplayError) as error:
        raise HTTPException(status_code=401, detail="status authorization failed") from error
    except TranslationRequestNotFoundError as error:
        raise HTTPException(status_code=404, detail="translation request not found") from error
    return response


def _dpop_access_token(authorization: str | None) -> str:
    if authorization is None:
        raise HTTPException(status_code=401, detail="DPoP authorization is required")
    scheme, separator, value = authorization.partition(" ")
    if separator != " " or scheme != "DPoP" or not value:
        raise HTTPException(status_code=401, detail="invalid authorization scheme")
    return value
