"""Safe logging defaults that never add user content to log records."""

import logging


def configure_logging(level: str) -> None:
    """Configure metadata-only process logging.

    Callers must pass identifiers and status metadata only. Message, audio,
    transcription, prompt, context, translation, tokens, and keys are forbidden.
    """

    logging.basicConfig(
        level=level.upper(),
        format="%(asctime)s %(levelname)s %(name)s %(message)s",
    )
