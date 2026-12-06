"""Per-process source limiter and trusted proxy behavior."""

import pytest
from httpx import ASGITransport, AsyncClient
from starlette.applications import Starlette
from starlette.responses import PlainTextResponse
from starlette.routing import Route

from sanovabase.api.source_rate_limit import LoginSourceRateLimitMiddleware


def _app(*, trusted_proxy_ips: tuple[str, ...] = ()) -> Starlette:
    async def endpoint(request):
        return PlainTextResponse("ok")

    app = Starlette(routes=[Route("/v1/auth/telegram/attempts", endpoint, methods=["POST"])])
    app.add_middleware(
        LoginSourceRateLimitMiddleware,
        max_requests=1,
        window_seconds=0.05,
        trusted_proxy_ips=trusted_proxy_ips,
    )
    return app


@pytest.mark.asyncio
async def test_source_budgets_are_separate_and_excess_is_limited() -> None:
    app = _app()
    async with (
        AsyncClient(
            transport=ASGITransport(app=app, client=("192.0.2.1", 1)), base_url="http://test"
        ) as first_client,
        AsyncClient(
            transport=ASGITransport(app=app, client=("192.0.2.1", 1)), base_url="http://test"
        ) as repeat_client,
        AsyncClient(
            transport=ASGITransport(app=app, client=("192.0.2.2", 1)), base_url="http://test"
        ) as other_client,
    ):
        first = await first_client.post("/v1/auth/telegram/attempts")
        limited = await repeat_client.post("/v1/auth/telegram/attempts")
        other_source = await other_client.post("/v1/auth/telegram/attempts")
    assert first.status_code == 200
    assert limited.status_code == 429
    assert other_source.status_code == 200


@pytest.mark.asyncio
async def test_window_resets_after_configured_period() -> None:
    app = _app()
    async with AsyncClient(transport=ASGITransport(app=app), base_url="http://test") as client:
        assert (await client.post("/v1/auth/telegram/attempts")).status_code == 200
        assert (await client.post("/v1/auth/telegram/attempts")).status_code == 429
        import asyncio

        await asyncio.sleep(0.06)
        assert (await client.post("/v1/auth/telegram/attempts")).status_code == 200


@pytest.mark.asyncio
async def test_trusted_proxy_forwards_source_but_untrusted_peer_cannot_choose_ip() -> None:
    trusted = _app(trusted_proxy_ips=("10.0.0.0/8",))
    async with AsyncClient(
        transport=ASGITransport(app=trusted, client=("10.0.0.1", 123)), base_url="http://test"
    ) as client:
        assert (
            await client.post(
                "/v1/auth/telegram/attempts", headers={"X-Forwarded-For": "198.51.100.1"}
            )
        ).status_code == 200
        assert (
            await client.post(
                "/v1/auth/telegram/attempts", headers={"X-Forwarded-For": "198.51.100.2"}
            )
        ).status_code == 200

    untrusted = _app(trusted_proxy_ips=("10.0.0.0/8",))
    async with AsyncClient(
        transport=ASGITransport(app=untrusted, client=("192.0.2.5", 123)), base_url="http://test"
    ) as client:
        assert (
            await client.post(
                "/v1/auth/telegram/attempts", headers={"X-Forwarded-For": "198.51.100.1"}
            )
        ).status_code == 200
        assert (
            await client.post(
                "/v1/auth/telegram/attempts", headers={"X-Forwarded-For": "198.51.100.2"}
            )
        ).status_code == 429
