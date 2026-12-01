import asyncio
from types import SimpleNamespace
from typing import cast

import pytest
from httpx import ASGITransport, AsyncClient

from sanovabase.api import app as app_module
from sanovabase.api.app import create_app, lifespan
from sanovabase.api.auth_runtime import AuthRuntime


async def test_health_endpoint() -> None:
    transport = ASGITransport(app=create_app())
    async with AsyncClient(transport=transport, base_url="http://test") as client:
        response = await client.get("/health")

    assert response.status_code == 200
    assert response.json() == {"status": "ok"}


async def test_lifespan_starts_and_stops_subscription_maintenance(
    monkeypatch: pytest.MonkeyPatch,
) -> None:
    started = asyncio.Event()
    stopped = asyncio.Event()

    async def fake_maintenance_loop(
        _session_factory: object,
        *,
        interval_seconds: int,
    ) -> None:
        assert interval_seconds == 60
        started.set()
        try:
            await asyncio.Event().wait()
        finally:
            stopped.set()

    monkeypatch.setattr(
        app_module,
        "run_subscription_maintenance_loop",
        fake_maintenance_loop,
    )
    runtime = cast(AuthRuntime, SimpleNamespace(session_factory=object()))
    application = create_app(auth_runtime=runtime)

    async with lifespan(application):
        await asyncio.wait_for(started.wait(), timeout=1)

    assert stopped.is_set()
