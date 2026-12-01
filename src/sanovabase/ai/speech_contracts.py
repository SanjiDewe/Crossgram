"""Provider-neutral speech-to-text contracts for transient audio processing."""

from dataclasses import dataclass
from enum import StrEnum
from typing import Protocol


@dataclass(frozen=True, slots=True)
class SpeechRecognitionRequest:
    audio: bytes
    audio_format: str
    duration_seconds: int
    sample_rate_hz: int
    language_hints: tuple[str, ...] = ()

    def __post_init__(self) -> None:
        if not self.audio:
            raise ValueError("audio must not be empty")
        if not self.audio_format.strip():
            raise ValueError("audio format must not be empty")
        if not 1 <= self.duration_seconds <= 180:
            raise ValueError("audio duration must be between 1 and 180 seconds")
        if self.sample_rate_hz <= 0:
            raise ValueError("audio sample rate must be positive")
        if len(self.language_hints) > 4:
            raise ValueError("at most four speech language hints are allowed")
        if any(not hint.strip() for hint in self.language_hints):
            raise ValueError("speech language hints must not be blank")


@dataclass(frozen=True, slots=True)
class SpeechRecognitionResult:
    transcript: str
    provider_request_id: str
    model: str
    processed_duration_seconds: int

    def __post_init__(self) -> None:
        if not self.transcript.strip():
            raise ValueError("speech transcript must not be empty")
        if self.processed_duration_seconds < 0:
            raise ValueError("processed audio duration must not be negative")


class SpeechRecognitionProvider(Protocol):
    async def transcribe(
        self,
        request: SpeechRecognitionRequest,
    ) -> SpeechRecognitionResult: ...


class SpeechRecognitionProviderError(RuntimeError):
    """Provider failure carrying only non-content billing evidence."""

    class UsageDisposition(StrEnum):
        UNKNOWN = "unknown"
        NOT_BILLABLE = "not_billable"
        BILLABLE = "billable"

    def __init__(
        self,
        message: str,
        *,
        provider_request_id: str | None = None,
        usage_disposition: UsageDisposition = UsageDisposition.UNKNOWN,
        processed_duration_seconds: int | None = None,
    ) -> None:
        super().__init__(message)
        if usage_disposition is self.UsageDisposition.BILLABLE:
            if processed_duration_seconds is None or processed_duration_seconds < 0:
                raise ValueError("billable speech errors require actual duration")
        elif processed_duration_seconds is not None:
            raise ValueError("actual duration requires billable disposition")
        self.provider_request_id = provider_request_id
        self.usage_disposition = usage_disposition
        self.processed_duration_seconds = processed_duration_seconds
