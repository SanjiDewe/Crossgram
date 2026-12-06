"""FastAPI application factory and process entrypoint."""

import asyncio
from collections.abc import AsyncIterator
from contextlib import asynccontextmanager, suppress

from fastapi import FastAPI

from sanovabase.api.admin_bot_routes import router as admin_bot_router
from sanovabase.api.auth_routes import router as auth_router
from sanovabase.api.auth_runtime import AuthRuntime, build_auth_runtime
from sanovabase.api.payment_routes import router as payment_router
from sanovabase.api.source_rate_limit import LoginSourceRateLimitMiddleware
from sanovabase.api.subscription_routes import router as subscription_router
from sanovabase.api.translation_routes import router as translation_router
from sanovabase.api.voice_body_limit import VoiceBodyLimitMiddleware
from sanovabase.api.voice_translation_routes import MAX_TRANSIENT_AUDIO_BYTES
from sanovabase.api.voice_translation_routes import router as voice_translation_router
from sanovabase.core.config import Settings, get_settings
from sanovabase.core.logging import configure_logging
from sanovabase.subscription.maintenance import run_subscription_maintenance_loop


@asynccontextmanager
async def lifespan(application: FastAPI) -> AsyncIterator[None]:
    settings = get_settings()
    configure_logging(settings.log_level)
    owned_runtime = False
    if application.state.auth_runtime is None:
        application.state.auth_runtime = build_auth_runtime(settings)
        owned_runtime = application.state.auth_runtime is not None
    runtime = application.state.auth_runtime
    maintenance_task: asyncio.Task[None] | None = None
    if runtime is not None:
        maintenance_task = asyncio.create_task(
            run_subscription_maintenance_loop(
                runtime.session_factory,
                interval_seconds=settings.subscription_maintenance_interval_seconds,
            ),
            name="subscription-maintenance",
        )
    try:
        yield
    finally:
        if maintenance_task is not None:
            maintenance_task.cancel()
            with suppress(asyncio.CancelledError):
                await maintenance_task
        if owned_runtime:
            await application.state.auth_runtime.close()


def create_app(
    *, auth_runtime: AuthRuntime | None = None, settings: Settings | None = None
) -> FastAPI:
    """Create an API instance without connecting to external services."""

    application = FastAPI(
        title="Sanovabase API",
        version="0.1.0",
        lifespan=lifespan,
    )
    application.state.auth_runtime = auth_runtime
    settings = settings if settings is not None else get_settings()
    application.add_middleware(
        LoginSourceRateLimitMiddleware,
        max_requests=(
            getattr(
                auth_runtime,
                "login_attempts_per_source_per_minute_limit",
                settings.login_attempts_per_source_per_minute_limit,
            )
        ),
        trusted_proxy_ips=(
            getattr(auth_runtime, "login_trusted_proxy_ips", settings.login_trusted_proxy_ips)
        ),
    )
    application.add_middleware(
        VoiceBodyLimitMiddleware,
        max_body_bytes=MAX_TRANSIENT_AUDIO_BYTES,
        max_concurrent_uploads=settings.voice_max_concurrent_uploads,
        admission_timeout_seconds=settings.voice_upload_admission_timeout_seconds,
    )
    application.include_router(admin_bot_router)
    application.include_router(auth_router)
    application.include_router(payment_router)
    application.include_router(subscription_router)
    application.include_router(translation_router)
    application.include_router(voice_translation_router)

    @application.get("/health", tags=["system"])
    async def health() -> dict[str, str]:
        return {"status": "ok"}

    return application


app = create_app()
