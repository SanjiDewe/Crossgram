"""ASGI body-size admission for the voice upload endpoint."""

import asyncio

import pytest
from fastapi import Body, FastAPI
from httpx import ASGITransport, AsyncClient

from sanovabase.api.app import create_app
from sanovabase.api.voice_body_limit import VoiceBodyLimitMiddleware
from sanovabase.api.voice_translation_routes import MAX_TRANSIENT_AUDIO_BYTES


@pytest.fixture
def limited_app() -> FastAPI:
    app = FastAPI()
    app.add_middleware(VoiceBodyLimitMiddleware, max_body_bytes=4)

    @app.post("/v1/voice-translation/requests")
    async def voice(body: bytes = Body()) -> dict[str, int]:
        return {"received": len(body)}

    @app.post("/other")
    async def other(body: bytes = Body()) -> dict[str, int]:
        return {"received": len(body)}

    return app


def _admission_app(*, timeout: float = 0.02) -> tuple[FastAPI, asyncio.Event, asyncio.Event]:
    app = FastAPI()
    entered = asyncio.Event()
    release = asyncio.Event()
    app.add_middleware(
        VoiceBodyLimitMiddleware,
        max_body_bytes=4,
        max_concurrent_uploads=1,
        admission_timeout_seconds=timeout,
    )

    @app.post("/v1/voice-translation/requests")
    async def voice(body: bytes = Body()) -> dict[str, int]:
        entered.set()
        await release.wait()
        return {"received": len(body)}

    return app, entered, release


@pytest.mark.asyncio
async def test_voice_admission_times_out_and_releases_slot_after_success() -> None:
    app, entered, release = _admission_app()
    async with AsyncClient(transport=ASGITransport(app=app), base_url="http://test") as client:
        first = asyncio.create_task(client.post("/v1/voice-translation/requests", content=b"a"))
        await entered.wait()
        timed_out = await client.post("/v1/voice-translation/requests", content=b"b")
        assert timed_out.status_code == 429
        release.set()
        assert (await first).status_code == 200
        assert (
            await client.post("/v1/voice-translation/requests", content=b"c")
        ).status_code == 200


@pytest.mark.asyncio
async def test_voice_admission_releases_slot_after_exception_and_cancellation() -> None:
    app = FastAPI()
    entered = asyncio.Event()
    release = asyncio.Event()
    app.add_middleware(VoiceBodyLimitMiddleware, max_body_bytes=4, max_concurrent_uploads=1)

    @app.post("/v1/voice-translation/requests")
    async def voice(body: bytes = Body()) -> dict[str, int]:
        entered.set()
        await release.wait()
        if body == b"fail":
            raise RuntimeError("synthetic failure")
        return {"received": len(body)}

    async with AsyncClient(transport=ASGITransport(app=app), base_url="http://test") as client:
        failed = asyncio.create_task(client.post("/v1/voice-translation/requests", content=b"fail"))
        await entered.wait()
        release.set()
        with pytest.raises(RuntimeError, match="synthetic failure"):
            await failed
        entered.clear()
        release.clear()
        cancelled = asyncio.create_task(
            client.post("/v1/voice-translation/requests", content=b"wait")
        )
        await entered.wait()
        cancelled.cancel()
        with pytest.raises(asyncio.CancelledError):
            await cancelled
        release.set()
        assert (
            await client.post("/v1/voice-translation/requests", content=b"ok")
        ).status_code == 200


@pytest.mark.asyncio
async def test_voice_disconnect_releases_slot() -> None:
    calls = 0

    async def endpoint(scope, receive, send):
        await receive()

    middleware = VoiceBodyLimitMiddleware(
        endpoint,
        max_body_bytes=4,
        max_concurrent_uploads=1,
        admission_timeout_seconds=0.02,
    )

    async def invoke(message_type: str) -> None:
        async def receive():
            return {"type": message_type}

        async def send(_message):
            return None

        await middleware(
            {
                "type": "http",
                "asgi": {"version": "3.0"},
                "http_version": "1.1",
                "method": "POST",
                "scheme": "http",
                "path": "/v1/voice-translation/requests",
                "raw_path": b"/v1/voice-translation/requests",
                "query_string": b"",
                "root_path": "",
                "headers": [],
                "client": ("127.0.0.1", 1),
                "server": ("testserver", 80),
            },
            receive,
            send,
        )

    await invoke("http.disconnect")

    async def body_once():
        nonlocal calls
        calls += 1
        return {"type": "http.request", "body": b"x", "more_body": False}

    async def send_ok(_message):
        return None

    async def endpoint_ok(scope, receive, send):
        await receive()

    middleware.app = endpoint_ok
    await middleware(
        {
            "type": "http",
            "asgi": {"version": "3.0"},
            "http_version": "1.1",
            "method": "POST",
            "scheme": "http",
            "path": "/v1/voice-translation/requests",
            "raw_path": b"/v1/voice-translation/requests",
            "query_string": b"",
            "root_path": "",
            "headers": [],
            "client": ("127.0.0.1", 1),
            "server": ("testserver", 80),
        },
        body_once,
        send_ok,
    )
    assert calls == 1


@pytest.mark.asyncio
@pytest.mark.parametrize("declared_length", [b"5", b"9" * 5000])
async def test_rejects_declared_oversize_without_reading_body(
    limited_app: FastAPI, declared_length: bytes
) -> None:
    read_count = 0
    responses: list[dict[str, object]] = []

    async def receive() -> dict[str, object]:
        nonlocal read_count
        read_count += 1
        raise AssertionError("oversized request body must not be read")

    async def send(message: dict[str, object]) -> None:
        responses.append(message)

    await limited_app(
        {
            "type": "http",
            "asgi": {"version": "3.0"},
            "http_version": "1.1",
            "method": "POST",
            "scheme": "http",
            "path": "/v1/voice-translation/requests",
            "raw_path": b"/v1/voice-translation/requests",
            "query_string": b"",
            "root_path": "",
            "headers": [(b"content-length", declared_length)],
            "client": ("127.0.0.1", 12345),
            "server": ("testserver", 80),
        },
        receive,
        send,
    )
    assert read_count == 0
    assert responses[0]["status"] == 413


@pytest.mark.asyncio
async def test_streamed_oversize_is_rejected_and_exact_limit_passes(
    limited_app: FastAPI,
) -> None:
    async def over_limit():
        yield b"abc"
        yield b"de"

    async with AsyncClient(
        transport=ASGITransport(app=limited_app), base_url="http://test"
    ) as client:
        rejected = await client.post("/v1/voice-translation/requests", content=over_limit())
        accepted = await client.post("/v1/voice-translation/requests", content=b"abcd")
        unrelated = await client.post("/other", content=b"12345")

    assert rejected.status_code == 413
    assert accepted.status_code == 200
    assert accepted.json() == {"received": 4}
    assert unrelated.status_code == 200
    assert unrelated.json() == {"received": 5}


@pytest.mark.asyncio
async def test_production_app_rejects_declared_oversize_before_auth() -> None:
    async with AsyncClient(
        transport=ASGITransport(app=create_app()), base_url="http://test"
    ) as client:
        response = await client.post(
            "/v1/voice-translation/requests",
            content=b"",
            headers={"Content-Length": str(MAX_TRANSIENT_AUDIO_BYTES + 1)},
        )
    assert response.status_code == 413
