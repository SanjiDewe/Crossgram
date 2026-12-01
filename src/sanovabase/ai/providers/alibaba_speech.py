"""Alibaba Model Studio Singapore Qwen-Audio ASR adapter.

The surrounding voice workflow depends only on ``SpeechRecognitionProvider``;
this module contains all Alibaba-specific request and response details.
"""

import base64
import re
from typing import Any
from urllib.parse import urlparse

import httpx

from sanovabase.ai.speech_contracts import (
    SpeechRecognitionProviderError,
    SpeechRecognitionRequest,
    SpeechRecognitionResult,
)

_SINGAPORE_WORKSPACE_HOST = re.compile(
    r"^[a-zA-Z0-9-]+\.ap-southeast-1\.maas\.aliyuncs\.com$"
)
_SINGAPORE_DASHSCOPE_HOST = "dashscope-intl.aliyuncs.com"
_FORMAT_DETAILS = {
    "aac": ("aac", "audio/aac"),
    "flac": ("flac", "audio/flac"),
    "m4a": ("m4a", "audio/mp4"),
    "mp3": ("mp3", "audio/mpeg"),
    "mp4": ("mp4", "audio/mp4"),
    "ogg": ("ogg", "audio/ogg"),
    "ogg-opus": ("ogg", "audio/ogg"),
    "opus": ("opus", "audio/ogg"),
    "wav": ("wav", "audio/wav"),
    "webm": ("webm", "audio/webm"),
}


class AlibabaSpeechRecognitionProvider:
    """Translate the provider-neutral speech contract to Qwen-Audio ASR."""

    def __init__(
        self,
        *,
        http: httpx.AsyncClient,
        api_key: str,
        base_url: str,
        model: str,
    ) -> None:
        if not api_key:
            raise ValueError("Alibaba API key must not be empty")
        if not model:
            raise ValueError("Alibaba speech model must not be empty")
        parsed = urlparse(base_url)
        is_singapore_host = parsed.hostname == _SINGAPORE_DASHSCOPE_HOST or (
            parsed.hostname is not None
            and _SINGAPORE_WORKSPACE_HOST.fullmatch(parsed.hostname) is not None
        )
        if (
            parsed.scheme != "https"
            or not is_singapore_host
            or parsed.path.rstrip("/") != "/compatible-mode/v1"
            or parsed.query
            or parsed.fragment
        ):
            raise ValueError("Alibaba base URL must be a Singapore HTTPS compatible-mode endpoint")
        self._http = http
        self._api_key = api_key
        self._endpoint = (
            f"{parsed.scheme}://{parsed.netloc}"
            "/api/v1/services/aigc/multimodal-generation/generation"
        )
        self._model = model

    async def transcribe(
        self,
        request: SpeechRecognitionRequest,
    ) -> SpeechRecognitionResult:
        format_details = _FORMAT_DETAILS.get(request.audio_format.lower())
        if format_details is None:
            raise SpeechRecognitionProviderError(
                "Alibaba speech audio format is unsupported",
                usage_disposition=SpeechRecognitionProviderError.UsageDisposition.NOT_BILLABLE,
            )
        provider_format, mime_type = format_details
        encoded_audio = base64.b64encode(request.audio).decode("ascii")
        try:
            response = await self._http.post(
                self._endpoint,
                headers={
                    "Authorization": f"Bearer {self._api_key}",
                    "Content-Type": "application/json",
                    "Accept": "application/json",
                },
                json={
                    "model": self._model,
                    "input": {
                        "messages": [
                            {
                                "role": "user",
                                "content": [
                                    {
                                        "type": "input_audio",
                                        "input_audio": {
                                            "data": (
                                                f"data:{mime_type};base64,{encoded_audio}"
                                            )
                                        },
                                    }
                                ],
                            }
                        ]
                    },
                    "parameters": {
                        "format": provider_format,
                        "sample_rate": str(request.sample_rate_hz),
                    },
                },
            )
        except httpx.RequestError as error:
            raise SpeechRecognitionProviderError(
                "Alibaba speech network outcome is unknown"
            ) from error

        request_id = _request_id(response, None)
        if response.is_error:
            raise SpeechRecognitionProviderError(
                "Alibaba speech request failed",
                provider_request_id=request_id,
            )
        try:
            payload = response.json()
        except ValueError as error:
            raise SpeechRecognitionProviderError(
                "Alibaba speech response is not valid JSON",
                provider_request_id=request_id,
            ) from error
        if not isinstance(payload, dict):
            raise SpeechRecognitionProviderError("Alibaba speech response must be an object")
        request_id = _request_id(response, payload)
        return SpeechRecognitionResult(
            transcript=_transcript(payload, request_id),
            provider_request_id=request_id,
            model=_string_or(payload.get("model"), self._model),
            processed_duration_seconds=request.duration_seconds,
        )


def _transcript(payload: dict[str, Any], request_id: str) -> str:
    output = payload.get("output")
    transcript = output.get("text") if isinstance(output, dict) else None
    if not isinstance(transcript, str) or not transcript.strip():
        raise SpeechRecognitionProviderError(
            "Alibaba returned an empty speech transcript",
            provider_request_id=request_id,
        )
    return transcript


def _request_id(response: httpx.Response, payload: dict[str, Any] | None) -> str:
    body_id = payload.get("request_id") if payload is not None else None
    if isinstance(body_id, str) and body_id:
        return body_id
    header_id = response.headers.get("x-request-id") or response.headers.get("request-id")
    return header_id or "unavailable"


def _string_or(value: object, fallback: str) -> str:
    return value if isinstance(value, str) and value else fallback
