"""Provider-neutral translation contracts."""

from dataclasses import dataclass
from enum import StrEnum
from typing import Protocol


@dataclass(frozen=True, slots=True)
class TranslationRequest:
    source_text: str
    target_language: str
    source_language: str = "auto"

    def __post_init__(self) -> None:
        if not self.source_text:
            raise ValueError("source text must not be empty")
        if len(self.source_text) > 4000:
            raise ValueError("source text exceeds the 4000-character product limit")
        if not self.target_language.strip():
            raise ValueError("target language must not be empty")
        if not self.source_language.strip():
            raise ValueError("source language must not be empty")


@dataclass(frozen=True, slots=True)
class ProviderUsageEvidence:
    source_characters: int
    provider_input_tokens: int | None
    provider_output_tokens: int | None
    provider_total_tokens: int | None


@dataclass(frozen=True, slots=True)
class TranslationResult:
    translated_text: str
    provider_request_id: str
    model: str
    usage: ProviderUsageEvidence


class TranslationProvider(Protocol):
    async def translate(self, request: TranslationRequest) -> TranslationResult: ...


class TranslationProviderError(RuntimeError):
    """A provider failure with non-content metadata safe for reconciliation."""

    class UsageDisposition(StrEnum):
        UNKNOWN = "unknown"
        NOT_BILLABLE = "not_billable"
        BILLABLE = "billable"

    def __init__(
        self,
        message: str,
        *,
        status_code: int | None = None,
        provider_request_id: str | None = None,
        usage_disposition: UsageDisposition = UsageDisposition.UNKNOWN,
        actual_source_characters: int | None = None,
    ) -> None:
        super().__init__(message)
        self.status_code = status_code
        self.provider_request_id = provider_request_id
        if usage_disposition is self.UsageDisposition.BILLABLE:
            if actual_source_characters is None or actual_source_characters < 0:
                raise ValueError("billable provider errors require actual usage")
        elif actual_source_characters is not None:
            raise ValueError("actual usage requires billable disposition")
        self.usage_disposition = usage_disposition
        self.actual_source_characters = actual_source_characters

    @property
    def usage_known(self) -> bool:
        return self.usage_disposition is not self.UsageDisposition.UNKNOWN
