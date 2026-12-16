# Sanovabase Product Decisions

Updated: 14 December 2026 (Asia/Jakarta)

This is the active English decision summary. The superseded detailed decision
record is retained locally under `docs/artifak/SANOVABASE_PRODUCT_DECISIONS.md`.

## Approved decisions

1. Crossgram is a Telegram client with optional AI translation, not a separate
   AI chat product.
2. Telegram/TDLib remains the authority for chat type, permissions, message
   status, media support, and native Telegram behavior.
3. Telegram sessions, TDLib databases, and authorization keys remain local to
   the user's device.
4. Sanovabase backend configuration, AI entitlement, subscription, quota, and
   device-link state are separate from Telegram's internal settings and state.
5. AI translation is contextual and explicit. Per-chat language settings must
   not leak into another chat, and translation must not create a second Telegram
   message.
6. Basic Telegram communication remains available when AI, subscription, or
   backend services are unavailable.
7. Android, iOS, Windows, and macOS remain supported targets. A platform is not
   considered ready from source inspection alone; it needs build and runtime
   evidence.

## Deferred or gated areas

Calls, Stories, Telegram-native payments, bot Web Apps, and secret chats require
their own TDLib contracts, permission/error states, security review, and
authorized real-device E2E evidence. They must not be represented as complete
because a model or placeholder UI exists.

## Authority and change control

The canonical specification, capability gap map, roadmap, and security
documents are the active references. Historical audits are not implementation
instructions. A product change must update the canonical specification and the
affected capability/readiness document before implementation is treated as
approved.
