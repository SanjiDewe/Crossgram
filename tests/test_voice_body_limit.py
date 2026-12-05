"""ASGI body-size admission for the voice upload endpoint."""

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
