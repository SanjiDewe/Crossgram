"""Reject oversized voice uploads before FastAPI buffers the request body."""

import asyncio
from collections import deque

from starlette.responses import JSONResponse
from starlette.types import ASGIApp, Message, Receive, Scope, Send


class VoiceBodyLimitMiddleware:
    def __init__(
        self,
        app: ASGIApp,
        *,
        max_body_bytes: int,
        max_concurrent_uploads: int = 2,
        admission_timeout_seconds: float = 1.0,
    ) -> None:
        self.app = app
        self.max_body_bytes = max_body_bytes
        self._upload_slots = asyncio.Semaphore(max_concurrent_uploads)
        self._admission_timeout_seconds = admission_timeout_seconds

    async def __call__(self, scope: Scope, receive: Receive, send: Send) -> None:
        if (
            scope["type"] != "http"
            or scope["method"] != "POST"
            or scope["path"] != "/v1/voice-translation/requests"
        ):
            await self.app(scope, receive, send)
            return

        try:
            await asyncio.wait_for(
                self._upload_slots.acquire(), timeout=self._admission_timeout_seconds
            )
        except TimeoutError:
            await JSONResponse(
                {"detail": "voice upload capacity is temporarily full"},
                status_code=429,
                headers={"Retry-After": "1"},
            )(scope, receive, send)
            return

        try:
            await self._handle_voice(scope, receive, send)
        finally:
            self._upload_slots.release()

    async def _handle_voice(self, scope: Scope, receive: Receive, send: Send) -> None:
        lengths = [
            value for name, value in scope["headers"] if name.lower() == b"content-length"
        ]
        if len(lengths) > 1 or (lengths and not lengths[0].isdigit()):
            await JSONResponse(
                {"detail": "invalid Content-Length"}, status_code=400
            )(scope, receive, send)
            return
        if lengths:
            claimed = lengths[0].lstrip(b"0") or b"0"
            maximum = str(self.max_body_bytes).encode("ascii")
            if len(claimed) > len(maximum) or (
                len(claimed) == len(maximum) and claimed > maximum
            ):
                await self._reject(scope, receive, send)
                return

        received_bytes = 0
        buffered: deque[Message] = deque()
        while True:
            message = await receive()
            if message["type"] == "http.disconnect":
                return
            received_bytes += len(message.get("body", b""))
            if received_bytes > self.max_body_bytes:
                await self._reject(scope, receive, send)
                return
            buffered.append(message)
            if not message.get("more_body", False):
                break

        async def replay_receive() -> Message:
            if buffered:
                return buffered.popleft()
            return await receive()

        await self.app(scope, replay_receive, send)

    async def _reject(self, scope: Scope, receive: Receive, send: Send) -> None:
        await JSONResponse(
            {"detail": f"voice request body exceeds {self.max_body_bytes} bytes"},
            status_code=413,
        )(scope, receive, send)
