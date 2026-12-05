from sanovabase.core.config import Settings


def test_secret_fields_are_not_exposed_in_repr() -> None:
    settings = Settings(
        alibaba_api_key="provider-secret",
        telegram_oidc_client_secret="oidc-secret",  # noqa: S106 - fake test value
        admin_bot_token="bot-secret",  # noqa: S106 - fake test value
    )

    rendered = repr(settings)

    assert "provider-secret" not in rendered
    assert "oidc-secret" not in rendered
    assert "bot-secret" not in rendered


def test_defaults_target_singapore_and_local_development() -> None:
    settings = Settings()

    assert settings.alibaba_region == "ap-southeast-1"
    assert settings.environment == "development"
    assert settings.subscription_maintenance_interval_seconds == 60
    assert settings.login_attempts_per_minute_limit == 60
    assert settings.ai_global_concurrency_limit == 8
    assert settings.ai_per_user_concurrency_limit == 2
    assert settings.ai_max_waiters == 32
    assert settings.ai_admission_timeout_seconds == 5
