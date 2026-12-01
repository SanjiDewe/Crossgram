import wave
from io import BytesIO

import pytest

from sanovabase.ai.audio_probe import InvalidAudioError, WavAudioProbe


def wav_audio(*, frames: int, sample_rate: int = 16000, channels: int = 1) -> bytes:
    output = BytesIO()
    with wave.open(output, "wb") as stream:
        stream.setnchannels(channels)
        stream.setsampwidth(2)
        stream.setframerate(sample_rate)
        stream.writeframes(b"\0\0" * channels * frames)
    return output.getvalue()


def test_derives_format_rate_and_ceiling_duration_from_wav_bytes() -> None:
    result = WavAudioProbe().probe(wav_audio(frames=16001))

    assert result.audio_format == "wav"
    assert result.sample_rate_hz == 16000
    assert result.duration_seconds == 2


@pytest.mark.parametrize("audio", [b"", b"not a wav", b"RIFF"])
def test_rejects_empty_or_invalid_container(audio: bytes) -> None:
    with pytest.raises(InvalidAudioError):
        WavAudioProbe().probe(audio)


def test_rejects_audio_longer_than_product_limit() -> None:
    with pytest.raises(InvalidAudioError, match="outside product limits"):
        WavAudioProbe().probe(wav_audio(frames=8000 * 181, sample_rate=8000))


def test_rejects_more_than_two_channels() -> None:
    with pytest.raises(InvalidAudioError, match="one or two channels"):
        WavAudioProbe().probe(wav_audio(frames=100, channels=3))
