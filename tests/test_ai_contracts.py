import pytest

from sanovabase.ai.contracts import (
    ProviderUsageEvidence,
    TranslationProvider,
    TranslationRequest,
    TranslationResult,
)


class FakeTranslationProvider:
    async def translate(self, request: TranslationRequest) -> TranslationResult:
        return TranslationResult(
            translated_text="translated",
            provider_request_id="fake-request",
            model="fake-model",
            usage=ProviderUsageEvidence(
                source_characters=len(request.source_text),
                provider_input_tokens=None,
                provider_output_tokens=None,
                provider_total_tokens=None,
            ),
        )


def accepts_translation_provider(_: TranslationProvider) -> None:
    pass


def test_fake_provider_satisfies_provider_neutral_contract() -> None:
    accepts_translation_provider(FakeTranslationProvider())


@pytest.mark.parametrize("source_text", ["", "x" * 4001])
def test_request_rejects_empty_or_oversized_source(source_text: str) -> None:
    with pytest.raises(ValueError):
        TranslationRequest(source_text=source_text, target_language="Indonesian")
