## TG Translator By Sanji Dewe

<p align="center">
  <img
     src="asset/TG-Translator.png"
    alt="TG Translator By Sanji Dewe"
    width="100%"
  />
</p>


# Sanovabase Telegram AI Communication

Sanovabase is a cross-platform Telegram communication client with optional AI translation. The approved Phase 1 communication baseline covers accessible private chats, basic groups, supergroups, and channels; common text, photo, video, file, and voice/audio messaging; and local TDLib sessions. AI is an optional layer and is not required for ordinary communication.

## Current status

**Current Android/TDLib checkpoint (13 December 2026):** the target branch `Crossgram-AndroidTest-Firebase` is at commit `79cd181`. GitHub Actions run `49118199168` passed TDLib builds for `arm64-v8a`, `armeabi-v7a`, and `x86_64`, preserved a universal Flutter APK, built a separate instrumentation APK pair, and validated the packaged native libraries. The resulting artifact was executed on a physical Pixel 8a (`akita`), Android API 34, through Firebase Test Lab; matrix `matrix-3sx5f1wmkyvcp` passed its one TDLib FFI instrumentation test. This evidence covers the native-loader scenario, not a real-account Telegram E2E or release-readiness claim. See the [CI handoff](Docs/CODEX_HANDOFF.md), [Android Firebase report](Docs/ANDROID_FIREBASE_E2E_REPORT.md), and the external execution report at `F:\Temp\Crossgram-Firebase-Run49118199168\FIREBASE_TEST_LAB_EXECUTION_REPORT.md` for details.

The backend is deployed at the Hostless URL and `/health` returned HTTP 200 in the Owner's reported check. That confirms process availability only. Current local Flutter test and analyzer results are recorded in the [capability gap map](Docs/SANOVABASE_TELEGRAM_CAPABILITY_GAP_MAP.md); they do not prove a Windows/iOS/macOS release build or real-account Telegram E2E. The Windows runtime still requires Telegram API ID/hash passed as compile-time `dart-define` values. Treat real-account messaging, group/channel, Saved Messages, voice-note, notification, and release readiness as pending until current authorized E2E and operational evidence is recorded.

The local client source covers truthful Telegram presence/group metadata in chat headers, group sender names and locally downloaded avatars, an in-app peer profile flow, clickable Telegram mentions, Enter-to-send/direct-translate draft clearing, a searchable Qwen-MT target picker separate from app locale, TDLib chat/contact/message search, mute and confirmed clear-history actions, custom folders, media transfer progress/cancel/retry, photo/video albums, in-app audio/video playback, and camera photo/video-note capture where supported. These are shared Flutter/TDLib changes intended for all configured platforms; source coverage does not establish each platform's build or runtime behavior. No platform has been removed from scope.

## Documentation

- [Historical development status and readiness snapshot (6 December)](Docs/DEVELOPMENT_IMPLEMENTATION_AUDIT_2026-12-06.md)
- [Current CI handoff and workflow evidence](Docs/CODEX_HANDOFF.md)
- [Android ARM64 investigation and superseding result](Docs/ANDROID_APK_ARM64_INVESTIGATION_REPORT.md)
- [Android Firebase audit and superseding execution](Docs/ANDROID_FIREBASE_E2E_REPORT.md)
- [Security audit findings](Docs/SECURITY_AUDIT_REPORT.md)
- [Security remediation plan](Docs/SECURITY_REMEDIATION_PLAN.md)
- [Implementation roadmap](Docs/SANOVABASE_IMPLEMENTATION_ROADMAP.md)
- [Canonical product specification](Docs/SANOVABASE_CANONICAL_SPEC.md)
- [Telegram capability comparison and remaining gaps](Docs/SANOVABASE_TELEGRAM_CAPABILITY_GAP_MAP.md)
- [Free Trial policy and implementation status](Docs/FREE_TRIAL_POLICY.md)
- [TDLib Android build lock](Docs/TDLIB_ANDROID_BUILD_LOCK.md)

Older dated status and audit documents are historical snapshots. Use the roadmap and capability gap map for the latest local implementation baseline; check GitHub Actions separately for CI on a specific commit.

## Backend development

Requirements: Python 3.14 and `uv`.

```powershell
uv sync --all-groups
uv run pytest
uv run uvicorn sanovabase.api.app:app --reload
```

Copy `.env.example` to `.env` and provide only the configuration needed for local development. Never commit credentials. Authentication routes fail closed until the database, Telegram OIDC credentials, redirect allowlist, and signing key are configured. Translation routes fail closed until the provider endpoint, API key, and model are configured.

The anonymous OIDC attempt endpoint has a configurable database-backed global issuance limit (`SANOVABASE_LOGIN_ATTEMPTS_PER_MINUTE_LIMIT`, default 60) and an in-process per-source limit (`SANOVABASE_LOGIN_ATTEMPTS_PER_SOURCE_PER_MINUTE_LIMIT`, default 10). Expired attempts are removed when a new attempt is issued. The source limit uses the ASGI peer address by default. Forwarded addresses are used only when the immediate peer matches `SANOVABASE_LOGIN_TRUSTED_PROXY_IPS`; arbitrary forwarding headers are ignored. The source limit is per worker, so a public deployment still needs trusted ingress rate limiting.

The voice upload endpoint rejects a declared body larger than 25 MiB before reading it and caps streamed uploads before FastAPI parses them. Configure the same limit at the ingress to reject excess traffic before it reaches the application server.

At most `SANOVABASE_VOICE_MAX_CONCURRENT_UPLOADS` (default 2) voice requests per worker may hold a buffered body or process it at a time. Waiting requests receive HTTP 429 after `SANOVABASE_VOICE_UPLOAD_ADMISSION_TIMEOUT_SECONDS` (default 1 second). The limit is per worker, so deployment-wide capacity scales with worker count; configure ingress concurrency and body limits as well. Audio remains memory-only and is not written to temporary files.

The Owner Admin Bot records command delivery separately from action execution. In its private chat, `/deliveries` lists updates requiring review, `/delivery <update_id>` shows a receipt, and `/retry_reply <update_id>` sends a safe acknowledgement after a reply delivery failure without executing the original command again. It does not recreate confirmation tokens or the original reply text. An action that failed before completion is reported as `action_failed` and cannot use reply retry.
Receipts created before this distinction are marked `legacy_unknown` because their old `delivery_failed` status could mean either an action error or a transport error; they cannot be retried safely.

## Container deployment

The repository `hostless.yaml` selects Docker builds from the repository root and configures `/health` for Hostless checks. The `Dockerfile` builds the Python API using the versions pinned in `uv.lock`. The container runs as a non-root user and starts Uvicorn on `0.0.0.0`, using the hosting platform's `PORT` value (default `8000`).

Set `SANOVABASE_DATABASE_URL` and other required secrets in the hosting provider's environment settings. Do not copy `.env` into the image or commit production credentials. Apply Alembic migrations as a separately controlled one-off operation before directing production traffic; the application container does not run migrations at startup. The image can be built locally with `docker build -t sanovabase-backend .`.

## Flutter client development

The client is in `apps/client`. Use the repository-local Flutter SDK:

```powershell
cd apps/client
& ..\..\.tools\flutter\bin\flutter.bat --no-version-check pub get
& ..\..\.tools\flutter\bin\flutter.bat --no-version-check analyze
& ..\..\.tools\flutter\bin\flutter.bat --no-version-check test
```

For Windows runtime setup, including the TDLib DLL artifact and required `dart-define` values, follow the [Flutter client Windows run guide](apps/client/README.md#run-on-windows).

Telegram sessions, TDLib authorization keys, and databases stay on the device. The backend must never receive a Telegram session or TDLib authorization key.
