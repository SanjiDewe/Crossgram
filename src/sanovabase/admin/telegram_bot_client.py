"""Minimal Telegram Bot API transport with redacted failures."""

from dataclasses import dataclass

import httpx


class TelegramBotTransportError(RuntimeError):
    def __init__(self, code: str, *, status_code: int | None = None) -> None:
        super().__init__(code)
        self.code = code
        self.status_code = status_code


@dataclass(slots=True)
class TelegramAdminBotClient:
    http: httpx.AsyncClient
    bot_token: str

    def __post_init__(self) -> None:
        if not self.bot_token.strip():
            raise ValueError("bot token must not be blank")

    async def send_message(self, *, chat_id: int, text: str) -> None:
        if not text or len(text) > 4096:
            raise ValueError("bot message must contain 1-4096 characters")
        try:
            response = await self.http.post(
                f"https://api.telegram.org/bot{self.bot_token}/sendMessage",
                json={
                    "chat_id": chat_id,
                    "text": text,
                    "disable_web_page_preview": True,
                },
            )
        except httpx.HTTPError:
            raise TelegramBotTransportError("telegram_bot_unavailable") from None
        if response.status_code != 200:
            raise TelegramBotTransportError(
                "telegram_bot_request_failed",
                status_code=response.status_code,
            )
        try:
            payload = response.json()
        except ValueError:
            raise TelegramBotTransportError("telegram_bot_invalid_response") from None
        if not isinstance(payload, dict) or payload.get("ok") is not True:
            raise TelegramBotTransportError("telegram_bot_rejected_request")
