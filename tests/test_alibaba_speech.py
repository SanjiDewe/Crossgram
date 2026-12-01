import base64

import httpx
import pytest

from sanovabase.ai.providers.alibaba_speech import AlibabaSpeechRecognitionProvider
from sanovabase.ai.speech_contracts import (
    SpeechRecognitionProviderError,
    SpeechRecognitionRequest,
)


def speech_request(*, audio_format: str = "wav") -> SpeechRecognitionRequest:
    return SpeechRecognitionRequest(
        audio=b"transient audio",
        audio_format=audio_format,
        duration_seconds=8,
        sample_rate_hz=16000,
        language_hints=("en", "id"),
    )


async def test_transcribes_using_native_singapore_endpoint_without_persisting_content() -> None:
    captured: httpx.Request | None = None

    def handler(request: httpx.Request) -> httpx.Response:
        nonlocal captured
        captured = request
        return httpx.Response(
            200,
            json={"output": {"text": "hello world"}, "request_id": "asr-123"},
        )

    async with httpx.AsyncClient(transport=httpx.MockTransport(handler)) as client:
        provider = AlibabaSpeechRecognitionProvider(
            http=client,
            api_key="secret-key",
            base_url="https://dashscope-intl.aliyuncs.com/compatible-mode/v1",
            model="qwen-audio-3.1-asr-flash",
        )
        result = await provider.transcribe(speech_request())

    assert captured is not None
    assert captured.url == (
        "https://dashscope-intl.aliyuncs.com/"
        "api/v1/services/aigc/multimodal-generation/generation"
    )
    assert captured.headers["Authorization"] == "Bearer secret-key"
    body = __import__("json").loads(captured.content)
    audio_data = body["input"]["messages"][0]["content"][0]["input_audio"]["data"]
    assert audio_data == (
        "data:audio/wav;base64," + base64.b64encode(b"transient audio").decode("ascii")
    )
    assert body["parameters"] == {"format": "wav", "sample_rate": "16000"}
    assert result.transcript == "hello world"
    assert result.provider_request_id == "asr-123"
    assert result.model == "qwen-audio-3.1-asr-flash"
    assert result.processed_duration_seconds == 8


async def test_legacy_ogg_opus_is_mapped_to_provider_ogg_format() -> None:
    captured_body: dict[str, object] = {}

    def handler(request: httpx.Request) -> httpx.Response:
        captured_body.update(__import__("json").loads(request.content))
        return httpx.Response(200, json={"output": {"text": "halo"}})

    async with httpx.AsyncClient(transport=httpx.MockTransport(handler)) as client:
        provider = AlibabaSpeechRecognitionProvider(
            http=client,
            api_key="secret-key",
            base_url="https://workspace.ap-southeast-1.maas.aliyuncs.com/compatible-mode/v1",
            model="qwen-audio-3.1-asr-flash",
        )
        await provider.transcribe(speech_request(audio_format="ogg-opus"))

    assert captured_body["parameters"] == {"format": "ogg", "sample_rate": "16000"}


async def test_unsupported_format_fails_before_network_and_is_not_billable() -> None:
    calls = 0

    def handler(_: httpx.Request) -> httpx.Response:
        nonlocal calls
        calls += 1
        return httpx.Response(500)

    async with httpx.AsyncClient(transport=httpx.MockTransport(handler)) as client:
        provider = AlibabaSpeechRecognitionProvider(
            http=client,
            api_key="secret-key",
            base_url="https://dashscope-intl.aliyuncs.com/compatible-mode/v1",
            model="qwen-audio-3.1-asr-flash",
        )
        with pytest.raises(SpeechRecognitionProviderError) as caught:
            await provider.transcribe(speech_request(audio_format="unknown"))

    assert calls == 0
    assert caught.value.usage_disposition == (
        SpeechRecognitionProviderError.UsageDisposition.NOT_BILLABLE
    )


async def test_provider_error_exposes_no_audio_or_transcript() -> None:
    transport = httpx.MockTransport(
        lambda _: httpx.Response(400, headers={"x-request-id": "bad"})
    )
    async with httpx.AsyncClient(
        transport=transport
    ) as client:
        provider = AlibabaSpeechRecognitionProvider(
            http=client,
            api_key="secret-key",
            base_url="https://dashscope-intl.aliyuncs.com/compatible-mode/v1",
            model="qwen-audio-3.1-asr-flash",
        )
        with pytest.raises(SpeechRecognitionProviderError) as caught:
            await provider.transcribe(speech_request())

    assert str(caught.value) == "Alibaba speech request failed"
    assert caught.value.provider_request_id == "bad"
    assert "transient" not in str(caught.value)


@pytest.mark.parametrize(
    "base_url",
    [
        "http://dashscope-intl.aliyuncs.com/compatible-mode/v1",
        "https://dashscope.aliyuncs.com/compatible-mode/v1",
        "https://dashscope-intl.aliyuncs.com/api/v1",
    ],
)
def test_rejects_non_singapore_or_non_compatible_configuration(base_url: str) -> None:
    with pytest.raises(ValueError, match="Singapore HTTPS compatible-mode"):
        AlibabaSpeechRecognitionProvider(
            http=httpx.AsyncClient(),
            api_key="secret-key",
            base_url=base_url,
            model="qwen-audio-3.1-asr-flash",
        )
