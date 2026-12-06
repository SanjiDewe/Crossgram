"""Runtime dependencies for authentication routes."""

import base64
from dataclasses import dataclass, field

import httpx
from cryptography.hazmat.primitives.asymmetric.ed25519 import Ed25519PrivateKey
from sqlalchemy import Engine, create_engine
from sqlalchemy.orm import Session, sessionmaker

from sanovabase.ai.admission import AiAdmissionController
from sanovabase.ai.audio_probe import AudioProbe, WavAudioProbe
from sanovabase.ai.contracts import TranslationProvider
from sanovabase.ai.providers.alibaba_speech import AlibabaSpeechRecognitionProvider
from sanovabase.ai.providers.alibaba_translation import AlibabaTranslationProvider
from sanovabase.ai.speech_contracts import SpeechRecognitionProvider
from sanovabase.core.config import Settings
from sanovabase.payment.contracts import (
    ChainVerificationProvider,
    InvoiceQuoteProvider,
    PaymentRouteCatalogProvider,
)


@dataclass(slots=True)
class AuthRuntime:
    session_factory: sessionmaker[Session]
    http: httpx.AsyncClient
    signing_key: Ed25519PrivateKey  # gitleaks:allow -- type name, not a credential
    oidc_client_id: str
    oidc_client_secret: str
    allowed_redirect_uris: frozenset[str]
    issuer: str
    audience: str
    login_attempts_per_minute_limit: int = 60
    login_attempts_per_source_per_minute_limit: int = 10
    login_trusted_proxy_ips: tuple[str, ...] = ()
    translation_provider: TranslationProvider | None = None
    speech_provider: SpeechRecognitionProvider | None = None
    audio_probe: AudioProbe | None = None
    admin_bot_token: str | None = None
    admin_bot_webhook_secret: str | None = None
    owner_telegram_user_id: int | None = None
    invoice_quote_provider: InvoiceQuoteProvider | None = None
    payment_route_catalog_provider: PaymentRouteCatalogProvider | None = None
    chain_verification_provider: ChainVerificationProvider | None = None
    ai_admission: AiAdmissionController = field(default_factory=AiAdmissionController)
    engine: Engine | None = None

    async def close(self) -> None:
        await self.http.aclose()
        if self.engine is not None:
            self.engine.dispose()


def build_auth_runtime(settings: Settings) -> AuthRuntime | None:
    """Build auth dependencies only when every required secret is configured."""

    signing_value = (
        settings.internal_signing_key.get_secret_value()
        if settings.internal_signing_key is not None
        else None
    )
    required = (
        settings.database_url,
        settings.telegram_oidc_client_id,
        settings.telegram_oidc_client_secret,
        signing_value,
    )
    redirects = frozenset(
        item.strip() for item in settings.telegram_oidc_redirect_uris.split(",") if item.strip()
    )
    if any(not value for value in required) or not redirects:
        return None
    assert settings.database_url is not None
    assert settings.telegram_oidc_client_id is not None
    assert settings.telegram_oidc_client_secret is not None
    assert signing_value is not None
    try:
        raw_key = base64.urlsafe_b64decode(signing_value + "=" * (-len(signing_value) % 4))
        signing_key = Ed25519PrivateKey.from_private_bytes(raw_key)
    except (ValueError, TypeError) as error:
        raise ValueError("internal signing key must encode one raw Ed25519 private key") from error
    engine = create_engine(settings.database_url, pool_pre_ping=True)
    http = httpx.AsyncClient(timeout=15)
    translation_provider: TranslationProvider | None = None
    speech_provider: SpeechRecognitionProvider | None = None
    if (
        settings.alibaba_api_key
        and settings.alibaba_base_url
        and settings.alibaba_translation_model
    ):
        translation_provider = AlibabaTranslationProvider(
            http=http,
            api_key=settings.alibaba_api_key,
            base_url=settings.alibaba_base_url,
            model=settings.alibaba_translation_model,
        )
    if settings.alibaba_api_key and settings.alibaba_base_url and settings.alibaba_stt_model:
        speech_provider = AlibabaSpeechRecognitionProvider(
            http=http,
            api_key=settings.alibaba_api_key,
            base_url=settings.alibaba_base_url,
            model=settings.alibaba_stt_model,
        )
    return AuthRuntime(
        session_factory=sessionmaker(engine, expire_on_commit=False),
        http=http,
        signing_key=signing_key,
        oidc_client_id=settings.telegram_oidc_client_id,
        oidc_client_secret=settings.telegram_oidc_client_secret,
        allowed_redirect_uris=redirects,
        issuer=settings.jwt_issuer,
        audience=settings.jwt_audience,
        login_attempts_per_minute_limit=settings.login_attempts_per_minute_limit,
        login_attempts_per_source_per_minute_limit=(
            settings.login_attempts_per_source_per_minute_limit
        ),
        login_trusted_proxy_ips=settings.login_trusted_proxy_ips,
        translation_provider=translation_provider,
        speech_provider=speech_provider,
        audio_probe=WavAudioProbe(),
        admin_bot_token=settings.admin_bot_token,
        admin_bot_webhook_secret=settings.admin_bot_webhook_secret,
        owner_telegram_user_id=settings.owner_telegram_user_id,
        ai_admission=AiAdmissionController(
            global_limit=settings.ai_global_concurrency_limit,
            per_user_limit=settings.ai_per_user_concurrency_limit,
            max_waiters=settings.ai_max_waiters,
            wait_timeout_seconds=settings.ai_admission_timeout_seconds,
        ),
        engine=engine,
    )
