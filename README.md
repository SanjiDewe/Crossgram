## Crossgram

<p align="center">
  <img
     src="asset/Crossgram-Repository-Banner.png"
     alt="Crossgram"
    width="100%"
  />
</p>


# Telegram with AI

Crossgram is a cross-platform Telegram communication client with optional AI translation. The approved Phase 1 communication baseline covers accessible private chats, basic groups, supergroups, and channels; common text, photo, video, file, and voice/audio messaging; and local TDLib sessions. AI is an optional layer and is not required for ordinary communication.

## Current status UNDER DEVELOPMENT

**Current platform checkpoint (16 December 2026):** Android has a successful physical Pixel 8a/API 34 Firebase Test Lab native-loader validation. Apple CI run `49237309223` passed native, Flutter, simulator, and XCTest packaging validation, but the artifact is unsigned; real-device iOS and macOS testing remains explicitly pending. The current local checkpoint branch is `repair-ui/ux-crossgram`, with source-derived Unigram chat/media/composer parity work and local verification recorded in the [project status](docs/PROJECT_STATUS.md). See also the [Apple real-device status](docs/APPLE_REAL_DEVICE_TEST_STATUS.md) and [Android Firebase report](docs/ANDROID_FIREBASE_E2E_REPORT.md).

The backend is deployed at the Hostless URL and `/health` returned HTTP 200 in the Owner's reported check. That confirms process availability only. Current local Flutter test and analyzer results are recorded in the [capability gap map](docs/SANOVABASE_TELEGRAM_CAPABILITY_GAP_MAP.md); they do not prove a Windows/iOS/macOS release build or real-account Telegram E2E. The Windows runtime still requires Telegram API ID/hash passed as compile-time `dart-define` values. Treat real-account messaging, group/channel, Saved Messages, voice-note, notification, and release readiness as pending until current authorized E2E and operational evidence is recorded.

The local client source covers truthful Telegram presence/group metadata in chat headers, group sender names and locally downloaded avatars, an in-app peer profile flow, clickable Telegram mentions, Enter-to-send/direct-translate draft clearing, a searchable Qwen-MT target picker separate from app locale, TDLib chat/contact/message search, mute and confirmed clear-history actions, custom folders, media transfer progress/cancel/retry, photo/video albums, in-app audio/video playback, and camera photo/video-note capture where supported. These are shared Flutter/TDLib changes intended for all configured platforms; source coverage does not establish each platform's build or runtime behavior. No platform has been removed from scope.

## Documentation

- [Current project status](docs/PROJECT_STATUS.md)
- [Current CI handoff and workflow evidence](docs/CODEX_HANDOFF.md)
- [Android Firebase execution report](docs/ANDROID_FIREBASE_E2E_REPORT.md)
- [Security audit findings](docs/SECURITY_AUDIT_REPORT.md)
- [Security remediation plan](docs/SECURITY_REMEDIATION_PLAN.md)
- [Implementation roadmap](docs/SANOVABASE_IMPLEMENTATION_ROADMAP.md)
- [Telegram capability comparison and remaining gaps](docs/SANOVABASE_TELEGRAM_CAPABILITY_GAP_MAP.md)
- [Free Trial policy and implementation status](docs/FREE_TRIAL_POLICY.md)
- [TDLib Android build lock](docs/TDLIB_ANDROID_BUILD_LOCK.md)

Older dated status, decision, and investigation documents are local artifacts under `docs/artifak/` and are not active project guidance.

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
