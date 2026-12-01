"""Backend-owned inspection contract for transient voice audio."""

import math
import wave
from dataclasses import dataclass
from io import BytesIO
from typing import Protocol


class InvalidAudioError(ValueError):
    """Raised when audio cannot be safely identified or measured."""


@dataclass(frozen=True, slots=True)
class ProbedAudio:
    audio_format: str
    duration_seconds: int
    sample_rate_hz: int

    def __post_init__(self) -> None:
        if not self.audio_format.strip():
            raise ValueError("audio format must not be empty")
        if not 1 <= self.duration_seconds <= 180:
            raise ValueError("audio duration must be between 1 and 180 seconds")
        if self.sample_rate_hz <= 0:
            raise ValueError("audio sample rate must be positive")


class AudioProbe(Protocol):
    """Derive trusted metadata from audio bytes; never trust client duration."""

    def probe(self, audio: bytes) -> ProbedAudio: ...


class WavAudioProbe:
    """Inspect uncompressed WAV bytes without trusting client metadata."""

    def probe(self, audio: bytes) -> ProbedAudio:
        if not audio:
            raise InvalidAudioError("audio must not be empty")
        try:
            with wave.open(BytesIO(audio), "rb") as stream:
                channels = stream.getnchannels()
                sample_width = stream.getsampwidth()
                sample_rate = stream.getframerate()
                frame_count = stream.getnframes()
                compression = stream.getcomptype()
        except (EOFError, wave.Error) as error:
            raise InvalidAudioError("audio is not a valid WAV container") from error
        if compression != "NONE":
            raise InvalidAudioError("compressed WAV audio is unsupported")
        if channels not in (1, 2):
            raise InvalidAudioError("WAV audio must contain one or two channels")
        if sample_width not in (1, 2, 3, 4):
            raise InvalidAudioError("WAV sample width is unsupported")
        if sample_rate <= 0 or frame_count <= 0:
            raise InvalidAudioError("WAV audio contains no measurable samples")
        duration_seconds = math.ceil(frame_count / sample_rate)
        try:
            return ProbedAudio(
                audio_format="wav",
                duration_seconds=duration_seconds,
                sample_rate_hz=sample_rate,
            )
        except ValueError as error:
            raise InvalidAudioError("WAV audio duration is outside product limits") from error
