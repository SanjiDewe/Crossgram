import pytest

from sanovabase.ai.speech_contracts import (
    SpeechRecognitionProvider,
    SpeechRecognitionRequest,
    SpeechRecognitionResult,
)


class FakeSpeechProvider:
    async def transcribe(
        self,
        request: SpeechRecognitionRequest,
    ) -> SpeechRecognitionResult:
        return SpeechRecognitionResult(
            transcript="hello",
            provider_request_id="fake-speech-request",
            model="fake-speech-model",
            processed_duration_seconds=request.duration_seconds,
        )


def accepts_speech_provider(_: SpeechRecognitionProvider) -> None:
    pass


def test_fake_speech_provider_satisfies_provider_neutral_contract() -> None:
    accepts_speech_provider(FakeSpeechProvider())


@pytest.mark.parametrize("duration", [0, 181])
def test_product_duration_limit_is_enforced(duration: int) -> None:
    with pytest.raises(ValueError, match="between 1 and 180"):
        SpeechRecognitionRequest(
            audio=b"audio",
            audio_format="wav",
            duration_seconds=duration,
            sample_rate_hz=16000,
        )


def test_more_than_four_language_hints_are_rejected() -> None:
    with pytest.raises(ValueError, match="four"):
        SpeechRecognitionRequest(
            audio=b"audio",
            audio_format="wav",
            duration_seconds=10,
            sample_rate_hz=16000,
            language_hints=("en", "id", "es", "fr", "de"),
        )


def test_non_positive_sample_rate_is_rejected() -> None:
    with pytest.raises(ValueError, match="sample rate"):
        SpeechRecognitionRequest(
            audio=b"audio",
            audio_format="wav",
            duration_seconds=10,
            sample_rate_hz=0,
        )
