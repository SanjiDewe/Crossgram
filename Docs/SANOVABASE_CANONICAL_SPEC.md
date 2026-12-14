# Sanovabase Canonical Product Specification

Updated: 14 December 2026 (Asia/Jakarta)

This English document is the active summary of the approved product boundary.
The previous Indonesian decision record is retained locally under
`docs/artifak/SANOVABASE_CANONICAL_SPEC.md`.

## Product boundary

Crossgram is a Telegram communication client with optional Sanovabase AI
translation. Ordinary Telegram communication must remain usable without AI,
subscription, or backend availability. The product is not a chatbot, a
ChatGPT clone, or an automation agent.

Supported communication includes accessible private chats, groups,
supergroups, and channels, subject to Telegram permissions and TDLib
capabilities. Text, photo, video, file, and voice/audio behavior follows the
capabilities actually exposed by Telegram/TDLib.

## Architecture and data boundary

- Flutter is the shared client layer for Android, iOS, Windows, and macOS.
- TDLib runs locally through platform-native bridges.
- TDLib databases, authorization keys, and Telegram sessions remain on-device.
- The Sanovabase backend must never receive Telegram sessions, TDLib keys, OTPs,
  or Telegram database files.
- Sanovabase backend settings and Telegram-native settings are separate state
  domains. A backend preference must not silently change a Telegram preference.
- AI provider credentials stay in backend secret configuration and never enter
  Flutter or Telegram payloads.

## Translation rules

AI translation is an explicit, contextual feature. Target language settings may
have a global default and a per-chat override. Incoming auto-translation is
off by default for groups and channels; manual translation remains available.
Outgoing translation is shown as an editable preview unless the user explicitly
enables direct sending. The displayed final translation must equal the payload
sent through TDLib. Failed or empty translation blocks sending rather than
falling back silently to source text.

Voice translation is speech-to-text followed by translation. It sends only the
final translated text; original audio and transcript are not sent as Telegram
messages. Incoming media is not analysed by AI in the current phase.

## Telegram-native behavior

The UI should feel familiar to Telegram while clearly remaining a Crossgram
product. Message identity, delivery/read status, permissions, notifications,
reply/forward/edit/delete, and media capability are sourced from TDLib. A
translation must remain part of the same message representation and must not
create a duplicate Telegram message or notification.

## Identity, privacy, and entitlement

Telegram identity is the primary user identity. Backend linking uses the
approved Telegram OIDC/PKCE and device-binding flow; the client must verify that
the OIDC identity matches the local TDLib account. Subscription and quota state
are authoritative on the backend. Telegram communication remains available
when AI entitlement is inactive.

Free Trial and paid subscription rules are documented separately in
[`FREE_TRIAL_POLICY.md`](FREE_TRIAL_POLICY.md). Security requirements are
documented in [`SECURITY_AUDIT_REPORT.md`](SECURITY_AUDIT_REPORT.md) and the
remediation plan.

## Readiness rule

Contracts, models, or UI alone do not make a feature complete. A feature is
complete only after platform build validation, capability/error handling, tests,
and authorized real-device E2E evidence satisfy the relevant roadmap gate.
