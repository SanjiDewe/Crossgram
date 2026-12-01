import base64

from cryptography.hazmat.primitives.asymmetric.ed25519 import Ed25519PrivateKey

from sanovabase.ai.audio_probe import WavAudioProbe
from sanovabase.ai.providers.alibaba_speech import AlibabaSpeechRecognitionProvider
from sanovabase.ai.providers.alibaba_translation import AlibabaTranslationProvider
from sanovabase.api.auth_runtime import build_auth_runtime
from sanovabase.core.config import Settings


async def test_runtime_injects_configured_providers_behind_neutral_contracts() -> None:
    signing_key = base64.urlsafe_b64encode(
        Ed25519PrivateKey.generate().private_bytes_raw()
    ).rstrip(b"=").decode()
    settings = Settings(
        database_url="sqlite+pysqlite:///:memory:",
        telegram_oidc_client_id="client-id",
        telegram_oidc_client_secret=signing_key,
        telegram_oidc_redirect_uris="sanovabase://auth/callback",
        internal_signing_key=signing_key,
        alibaba_api_key="provider-secret",
        alibaba_base_url="https://dashscope-intl.aliyuncs.com/compatible-mode/v1",
        alibaba_translation_model="translation-model",
        alibaba_stt_model="speech-model",
    )

    runtime = build_auth_runtime(settings)

    assert runtime is not None
    assert isinstance(runtime.translation_provider, AlibabaTranslationProvider)
    assert isinstance(runtime.speech_provider, AlibabaSpeechRecognitionProvider)
    assert isinstance(runtime.audio_probe, WavAudioProbe)
    await runtime.close()
