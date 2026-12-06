"""Bounded per-peer rate limiting for anonymous login attempt issuance."""

from collections import deque
from ipaddress import ip_address, ip_network
from time import monotonic

from starlette.responses import JSONResponse
from starlette.types import ASGIApp, Receive, Scope, Send


class LoginSourceRateLimitMiddleware:
    def __init__(
        self,
        app: ASGIApp,
        *,
        max_requests: int,
        window_seconds: float = 60.0,
        max_sources: int = 10_000,
        trusted_proxy_ips: tuple[str, ...] = (),
    ) -> None:
        self.app = app
        self.max_requests = max_requests
        self.window_seconds = window_seconds
        self.max_sources = max_sources
        self.trusted_proxy_networks = tuple(ip_network(item) for item in trusted_proxy_ips)
        self._events: dict[str, deque[float]] = {}

    async def __call__(self, scope: Scope, receive: Receive, send: Send) -> None:
        if (scope["type"], scope["method"], scope["path"]) != (
            "http",
            "POST",
            "/v1/auth/telegram/attempts",
        ):
            await self.app(scope, receive, send)
            return

        # ASGI peer is supplied by the server. Forwarding is honored only when
        # the immediate peer is explicitly listed as a trusted proxy.
        client = scope.get("client")
        peer = str(client[0]) if client else "unknown"
        source = self._source_address(peer, scope["headers"])
        now = monotonic()
        events = self._events.get(source)
        if events is None:
            if len(self._events) >= self.max_sources:
                oldest = min(self._events, key=lambda key: self._events[key][-1])
                del self._events[oldest]
            events = self._events[source] = deque()
        while events and events[0] <= now - self.window_seconds:
            events.popleft()
        if len(events) >= self.max_requests:
            await JSONResponse(
                {"detail": "login attempt source capacity is temporarily full"},
                status_code=429,
                headers={"Retry-After": str(max(1, int(self.window_seconds)))},
            )(scope, receive, send)
            return
        events.append(now)
        await self.app(scope, receive, send)

    def _source_address(self, peer: str, headers: list[tuple[bytes, bytes]]) -> str:
        try:
            peer_ip = ip_address(peer)
        except ValueError:
            return peer
        if not any(peer_ip in network for network in self.trusted_proxy_networks):
            return peer
        forwarded = [value for name, value in headers if name.lower() == b"x-forwarded-for"]
        if len(forwarded) != 1:
            return peer
        try:
            chain = [ip_address(item.strip()) for item in forwarded[0].decode("ascii").split(",")]
        except (UnicodeDecodeError, ValueError):
            return peer
        for candidate in reversed(chain):
            if not any(candidate in network for network in self.trusted_proxy_networks):
                return str(candidate)
        return str(chain[0]) if chain else peer
