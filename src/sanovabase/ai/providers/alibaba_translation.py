"""Alibaba Model Studio Singapore Qwen-MT HTTP adapter."""

import re
from typing import Any
from urllib.parse import urlparse

import httpx

from sanovabase.ai.contracts import (
    ProviderUsageEvidence,
    TranslationProviderError,
    TranslationRequest,
    TranslationResult,
)

_SINGAPORE_WORKSPACE_HOST = re.compile(r"^[a-zA-Z0-9-]+\.ap-southeast-1\.maas\.aliyuncs\.com$")
_SINGAPORE_DASHSCOPE_HOST = "dashscope-intl.aliyuncs.com"


class AlibabaTranslationProvider:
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
            raise ValueError("Alibaba translation model must not be empty")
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
        self._endpoint = f"{base_url.rstrip('/')}/chat/completions"
        self._model = model

    async def translate(self, request: TranslationRequest) -> TranslationResult:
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
                    "messages": [{"role": "user", "content": request.source_text}],
                    "translation_options": {
                        "source_lang": request.source_language,
                        "target_lang": request.target_language,
                    },
                },
            )
        except httpx.RequestError as error:
            raise TranslationProviderError(
                "Alibaba translation network outcome is unknown"
            ) from error
        request_id = _request_id(response, None)
        if response.is_error:
            raise TranslationProviderError(
                "Alibaba translation request failed",
                status_code=response.status_code,
                provider_request_id=request_id,
            )
        try:
            payload = response.json()
        except ValueError as error:
            raise TranslationProviderError(
                "Alibaba translation response is not valid JSON",
                status_code=response.status_code,
                provider_request_id=request_id,
            ) from error
        if not isinstance(payload, dict):
            raise TranslationProviderError("Alibaba translation response must be an object")
        request_id = _request_id(response, payload)
        translated_text = _translated_text(payload)
        usage = payload.get("usage")
        usage_object = usage if isinstance(usage, dict) else {}
        return TranslationResult(
            translated_text=translated_text,
            provider_request_id=request_id,
            model=_string_or(payload.get("model"), self._model),
            usage=ProviderUsageEvidence(
                source_characters=len(request.source_text),
                provider_input_tokens=_non_negative_int(usage_object.get("prompt_tokens")),
                provider_output_tokens=_non_negative_int(usage_object.get("completion_tokens")),
                provider_total_tokens=_non_negative_int(usage_object.get("total_tokens")),
            ),
        )


def _translated_text(payload: dict[str, Any]) -> str:
    choices = payload.get("choices")
    if not isinstance(choices, list) or len(choices) != 1:
        raise TranslationProviderError("Alibaba response must contain exactly one choice")
    choice = choices[0]
    message = choice.get("message") if isinstance(choice, dict) else None
    content = message.get("content") if isinstance(message, dict) else None
    if not isinstance(content, str) or not content.strip():
        raise TranslationProviderError("Alibaba returned an empty translation")
    return content


def _request_id(response: httpx.Response, payload: dict[str, Any] | None) -> str:
    body_id = payload.get("id") if payload is not None else None
    if isinstance(body_id, str) and body_id:
        return body_id
    header_id = response.headers.get("x-request-id") or response.headers.get("request-id")
    return header_id or "unavailable"


def _non_negative_int(value: object) -> int | None:
    if isinstance(value, int) and not isinstance(value, bool) and value >= 0:
        return value
    return None


def _string_or(value: object, fallback: str) -> str:
    return value if isinstance(value, str) and value else fallback
