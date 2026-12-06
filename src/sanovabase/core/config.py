"""Environment-backed application configuration.

Secrets remain backend-only and are excluded from repr/serialization by default.
"""

from functools import lru_cache

from pydantic import Field, SecretStr
from pydantic_settings import BaseSettings, SettingsConfigDict


class Settings(BaseSettings):
    """Sanovabase backend settings loaded from environment variables."""

    model_config = SettingsConfigDict(
        env_file=".env",
        env_prefix="SANOVABASE_",
        extra="ignore",
        case_sensitive=False,
    )

    environment: str = "development"
    log_level: str = "INFO"
    api_host: str = "127.0.0.1"
    api_port: int = 8000
    subscription_maintenance_interval_seconds: int = Field(default=60, ge=5, le=3600)
    login_attempts_per_minute_limit: int = Field(default=60, ge=1, le=1000)
    login_attempts_per_source_per_minute_limit: int = Field(default=10, ge=1, le=1000)
    login_trusted_proxy_ips: tuple[str, ...] = ()
    voice_max_concurrent_uploads: int = Field(default=2, ge=1, le=128)
    voice_upload_admission_timeout_seconds: float = Field(default=1.0, ge=0.1, le=60)
    ai_global_concurrency_limit: int = Field(default=8, ge=1, le=128)
    ai_per_user_concurrency_limit: int = Field(default=2, ge=1, le=128)
    ai_max_waiters: int = Field(default=32, ge=0, le=1000)
    ai_admission_timeout_seconds: float = Field(default=5.0, ge=0.1, le=60)

    database_url: str | None = Field(default=None, repr=False)
    alibaba_api_key: str | None = Field(default=None, repr=False)
    alibaba_base_url: str | None = None
    alibaba_region: str = "ap-southeast-1"
    alibaba_translation_model: str | None = None
    alibaba_stt_model: str | None = None

    telegram_oidc_issuer: str | None = None
    telegram_oidc_client_id: str | None = None
    telegram_oidc_client_secret: str | None = Field(default=None, repr=False)
    telegram_oidc_redirect_uris: str = ""

    jwt_issuer: str = "https://api.sanovabase.local"
    jwt_audience: str = "sanovabase-client"
    internal_signing_key: SecretStr | None = Field(default=None, repr=False)

    admin_bot_token: str | None = Field(default=None, repr=False)
    admin_bot_webhook_secret: str | None = Field(default=None, repr=False)
    owner_telegram_user_id: int | None = None


@lru_cache(maxsize=1)
def get_settings() -> Settings:
    """Return one immutable-by-convention settings instance per process."""

    return Settings()
