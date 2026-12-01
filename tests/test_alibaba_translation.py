import json

import httpx
import pytest

from sanovabase.ai.contracts import TranslationProviderError, TranslationRequest
from sanovabase.ai.providers.alibaba_translation import AlibabaTranslationProvider

BASE_URL = "https://workspace-123.ap-southeast-1.maas.aliyuncs.com/compatible-mode/v1"
LEGACY_SINGAPORE_BASE_URL = "https://dashscope-intl.aliyuncs.com/compatible-mode/v1"
API_CREDENTIAL = "test-provider-credential"


@pytest.mark.asyncio
async def test_sends_qwen_mt_contract_and_maps_usage_evidence() -> None:
    async def handler(request: httpx.Request) -> httpx.Response:
        assert str(request.url) == f"{BASE_URL}/chat/completions"
        assert request.headers["authorization"] == f"Bearer {API_CREDENTIAL}"
        body = json.loads(request.content)
        assert body == {
            "model": "configured-translation-model",
            "messages": [{"role": "user", "content": "hello"}],
            "translation_options": {
                "source_lang": "auto",
                "target_lang": "Indonesian",
            },
        }
        return httpx.Response(
            200,
            json={
                "id": "provider-request-1",
                "model": "configured-translation-model",
                "choices": [{"message": {"content": "halo"}}],
                "usage": {
                    "prompt_tokens": 4,
                    "completion_tokens": 2,
                    "total_tokens": 6,
                },
            },
        )

    async with httpx.AsyncClient(transport=httpx.MockTransport(handler)) as http:
        provider = AlibabaTranslationProvider(
            http=http,
            api_key=API_CREDENTIAL,
            base_url=BASE_URL,
            model="configured-translation-model",
        )
        result = await provider.translate(
            TranslationRequest(source_text="hello", target_language="Indonesian")
        )

    assert result.translated_text == "halo"
    assert result.provider_request_id == "provider-request-1"
    assert result.usage.source_characters == 5
    assert result.usage.provider_total_tokens == 6


@pytest.mark.asyncio
async def test_accepts_documented_legacy_singapore_compatible_endpoint() -> None:
    async with httpx.AsyncClient() as http:
        provider = AlibabaTranslationProvider(
            http=http,
            api_key=API_CREDENTIAL,
            base_url=LEGACY_SINGAPORE_BASE_URL,
            model="configured-model",
        )

    assert provider is not None


@pytest.mark.asyncio
async def test_empty_translation_is_a_provider_failure() -> None:
    def handler(_: httpx.Request) -> httpx.Response:
        return httpx.Response(
            200,
            json={
                "id": "provider-request-2",
                "choices": [{"message": {"content": ""}}],
            },
        )

    async with httpx.AsyncClient(transport=httpx.MockTransport(handler)) as http:
        provider = AlibabaTranslationProvider(
            http=http,
            api_key=API_CREDENTIAL,
            base_url=BASE_URL,
            model="configured-model",
        )
        with pytest.raises(TranslationProviderError, match="empty translation"):
            await provider.translate(
                TranslationRequest(source_text="hello", target_language="Indonesian")
            )


@pytest.mark.asyncio
async def test_http_failure_reports_metadata_without_source_content() -> None:
    def handler(_: httpx.Request) -> httpx.Response:
        return httpx.Response(429, headers={"x-request-id": "rate-limited-request"})

    source = "private message content"
    async with httpx.AsyncClient(transport=httpx.MockTransport(handler)) as http:
        provider = AlibabaTranslationProvider(
            http=http,
            api_key=API_CREDENTIAL,
            base_url=BASE_URL,
            model="configured-model",
        )
        with pytest.raises(TranslationProviderError) as captured:
            await provider.translate(
                TranslationRequest(source_text=source, target_language="Indonesian")
            )

    assert captured.value.status_code == 429
    assert captured.value.provider_request_id == "rate-limited-request"
    assert captured.value.usage_known is False
    assert source not in str(captured.value)


@pytest.mark.asyncio
async def test_network_failure_has_unknown_usage_and_no_content() -> None:
    def handler(request: httpx.Request) -> httpx.Response:
        raise httpx.ConnectError("connection refused", request=request)

    source = "sensitive source text"
    async with httpx.AsyncClient(transport=httpx.MockTransport(handler)) as http:
        provider = AlibabaTranslationProvider(
            http=http,
            api_key=API_CREDENTIAL,
            base_url=BASE_URL,
            model="configured-model",
        )
        with pytest.raises(TranslationProviderError) as captured:
            await provider.translate(
                TranslationRequest(source_text=source, target_language="Indonesian")
            )

    assert captured.value.usage_known is False
    assert source not in str(captured.value)


@pytest.mark.parametrize(
    "base_url",
    [
        "http://workspace.ap-southeast-1.maas.aliyuncs.com/compatible-mode/v1",
        "https://dashscope.aliyuncs.com/compatible-mode/v1",
        "https://workspace.us-east-1.maas.aliyuncs.com/compatible-mode/v1",
        "https://workspace.ap-southeast-1.maas.aliyuncs.com/api/v1",
    ],
)
def test_rejects_non_singapore_or_non_compatible_endpoint(base_url: str) -> None:
    with pytest.raises(ValueError, match="Singapore HTTPS compatible-mode"):
        AlibabaTranslationProvider(
            http=httpx.AsyncClient(),
            api_key=API_CREDENTIAL,
            base_url=base_url,
            model="configured-model",
        )
