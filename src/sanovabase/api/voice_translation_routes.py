"""Protected transient voice-to-text-to-translation HTTP boundary."""

from datetime import UTC, datetime
from typing import Annotated

import jwt
from fastapi import APIRouter, Body, Header, HTTPException, Path
from pydantic import BaseModel

from sanovabase.ai.admission import AiAdmissionTimeoutError, AiBackpressureError
from sanovabase.ai.audio_probe import InvalidAudioError
from sanovabase.ai.contracts import TranslationProviderError
from sanovabase.ai.speech_contracts import (
    SpeechRecognitionProviderError,
    SpeechRecognitionRequest,
)
from sanovabase.ai.translation_service import ProviderUsageMismatchError
from sanovabase.ai.voice_translation_service import (
    DuplicateVoiceTranslationRequestError,
    SpeechUsageMismatchError,
    VoiceTranslationCancelledError,
    VoiceTranslationRequestNotFoundError,
    process_voice_translation,
    request_voice_translation_cancellation,
)
from sanovabase.api.auth_routes import AuthDependency
from sanovabase.identity.request_proof import (
    InvalidRequestProofError,
    RequestProofReplayError,
    verify_request_proof,
)
from sanovabase.subscription.free_trial_service import (
    FREE_TRIAL_PLAN_CODE,
    FreeTrialRequestLimitExceededError,
    FreeTrialTextQuotaExhaustedError,
    FreeTrialUnavailableError,
    resolve_ai_entitlement,
)
from sanovabase.subscription.quota_service import (
    InsufficientQuotaError,
    QuotaBalanceNotFoundError,
    ReservationConflictError,
    TrialDailyRequestLimitExceededError,
)

router = APIRouter(prefix="/v1/voice-translation", tags=["voice-translation"])
MAX_TRANSIENT_AUDIO_BYTES = 25 * 1024 * 1024


class VoiceTranslationApiResponse(BaseModel):
    request_key: str
    transcript: str
    translated_text: str
    processed_duration_seconds: int


class VoiceCancellationResponse(BaseModel):
    request_key: str
    status: str


@router.post("/requests", response_model=VoiceTranslationApiResponse)
async def translate_voice(
    runtime: AuthDependency,
    audio: Annotated[bytes, Body(min_length=1, max_length=MAX_TRANSIENT_AUDIO_BYTES)],
    request_key: Annotated[str, Header(alias="X-Request-Key", min_length=1, max_length=112)],
    target_language: Annotated[
        str, Header(alias="X-Target-Language", min_length=1, max_length=128)
    ],
    authorization: Annotated[str | None, Header()] = None,
    dpop: Annotated[str | None, Header(alias="DPoP")] = None,
    language_hints: Annotated[str | None, Header(alias="X-Language-Hints")] = None,
) -> VoiceTranslationApiResponse:
    speech_provider = runtime.speech_provider
    translation_provider = runtime.translation_provider
    audio_probe = runtime.audio_probe
    if speech_provider is None or translation_provider is None or audio_probe is None:
        raise HTTPException(status_code=503, detail="voice translation is not configured")
    access_token = _dpop_access_token(authorization)
    if dpop is None:
        raise HTTPException(status_code=401, detail="DPoP proof is required")
    now = datetime.now(UTC)
    try:
        with runtime.session_factory.begin() as session:
            proof = verify_request_proof(
                session,
                access_token=access_token,
                proof_token=dpop,
                method="POST",
                target="/v1/voice-translation/requests",
                access_verification_key=runtime.signing_key.public_key(),
                issuer=runtime.issuer,
                audience=runtime.audience,
                now=now,
            )
            user_id = proof.app_session.user_id
    except (jwt.PyJWTError, InvalidRequestProofError, RequestProofReplayError) as error:
        raise HTTPException(status_code=401, detail="voice authorization failed") from error

    try:
        probed = audio_probe.probe(audio)
        hints = tuple(item.strip() for item in (language_hints or "").split(",") if item.strip())
        speech_request = SpeechRecognitionRequest(
            audio=audio,
            audio_format=probed.audio_format,
            duration_seconds=probed.duration_seconds,
            sample_rate_hz=probed.sample_rate_hz,
            language_hints=hints,
        )
    except (InvalidAudioError, ValueError) as error:
        raise HTTPException(status_code=422, detail="invalid or unsupported audio") from error

    try:
        async with runtime.ai_admission.slot(user_id):
            now = datetime.now(UTC)
            with runtime.session_factory.begin() as session:
                subscription = resolve_ai_entitlement(
                    session,
                    user_id=user_id,
                    request_kind="voice",
                    request_units=speech_request.duration_seconds,
                    now=now,
                )
            result = await process_voice_translation(
                runtime.session_factory,
                speech_provider,
                translation_provider,
                request_key=request_key,
                subscription_id=subscription.id,
                speech_request=speech_request,
                target_language=target_language,
                clock=lambda: datetime.now(UTC),
                daily_request_kind=(
                    "voice" if subscription.plan_code == FREE_TRIAL_PLAN_CODE else None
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
    except FreeTrialTextQuotaExhaustedError as error:
        raise HTTPException(status_code=402, detail="insufficient translation quota") from error
    except FreeTrialUnavailableError as error:
        raise HTTPException(status_code=403, detail="free trial is unavailable") from error
    except (InsufficientQuotaError, QuotaBalanceNotFoundError) as error:
        raise HTTPException(status_code=402, detail="insufficient voice quota") from error
    except (DuplicateVoiceTranslationRequestError, ReservationConflictError) as error:
        raise HTTPException(status_code=409, detail=str(error)) from error
    except (SpeechRecognitionProviderError, TranslationProviderError) as error:
        raise HTTPException(status_code=502, detail="voice provider failed") from error
    except (SpeechUsageMismatchError, ProviderUsageMismatchError) as error:
        raise HTTPException(status_code=502, detail="provider usage evidence is invalid") from error
    except VoiceTranslationCancelledError as error:
        raise HTTPException(status_code=409, detail="voice translation was cancelled") from error
    return VoiceTranslationApiResponse(
        request_key=request_key,
        transcript=result.transcript,
        translated_text=result.translated_text,
        processed_duration_seconds=result.processed_duration_seconds,
    )


@router.post("/requests/{request_key}/cancel", response_model=VoiceCancellationResponse)
def cancel_voice_translation(
    runtime: AuthDependency,
    request_key: Annotated[str, Path(min_length=1, max_length=112)],
    authorization: Annotated[str | None, Header()] = None,
    dpop: Annotated[str | None, Header(alias="DPoP")] = None,
) -> VoiceCancellationResponse:
    access_token = _dpop_access_token(authorization)
    if dpop is None:
        raise HTTPException(status_code=401, detail="DPoP proof is required")
    now = datetime.now(UTC)
    target = f"/v1/voice-translation/requests/{request_key}/cancel"
    try:
        with runtime.session_factory.begin() as session:
            proof = verify_request_proof(
                session,
                access_token=access_token,
                proof_token=dpop,
                method="POST",
                target=target,
                access_verification_key=runtime.signing_key.public_key(),
                issuer=runtime.issuer,
                audience=runtime.audience,
                now=now,
            )
            ai_request = request_voice_translation_cancellation(
                session,
                request_key=request_key,
                user_id=proof.app_session.user_id,
                now=now,
            )
    except (jwt.PyJWTError, InvalidRequestProofError, RequestProofReplayError) as error:
        raise HTTPException(status_code=401, detail="cancellation authorization failed") from error
    except VoiceTranslationRequestNotFoundError as error:
        raise HTTPException(status_code=404, detail="voice request not found") from error
    return VoiceCancellationResponse(request_key=request_key, status=ai_request.status)


def _dpop_access_token(authorization: str | None) -> str:
    if authorization is None:
        raise HTTPException(status_code=401, detail="DPoP authorization is required")
    scheme, separator, value = authorization.partition(" ")
    if separator != " " or scheme != "DPoP" or not value:
        raise HTTPException(status_code=401, detail="invalid authorization scheme")
    return value
