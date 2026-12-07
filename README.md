# Sanovabase Telegram AI Communication

Sanovabase is a cross-platform Flutter client backed by a Python 3.14 service. Phase 1 focuses on private Telegram chats, local TDLib sessions, text translation, and voice-to-text translation without persistent storage of AI content.

## Current status

As of 6 December 2026, GitHub Actions shows the latest run for every workflow on `main` completed successfully. These runs are on different commits: Backend/PostgreSQL and Secret Scan passed on `56652b1`; Apple integration passed on `6ece432`; Android build and TDLib integration passed on `c32b6b2`; Flutter quality and Windows build passed on `42ea40d`. Only Secret Scan ran on the current remote `main` commit `56652b1`; path filters skipped unrelated workflows. See the [current development audit](Docs/DEVELOPMENT_IMPLEMENTATION_AUDIT_2026-12-06.md) and [CI handoff](Docs/CODEX_HANDOFF.md) for run links and limits.

The backend is deployed at the Hostless URL and `/health` has returned HTTP 200 in the user's reported check. Health status confirms process availability only. A successful CI run does not prove complete Telegram sign-in, live send/receive, production payment, physical-device E2E, or release readiness. The local Windows login flow still needs a fresh run with valid Telegram API ID/hash `dart-define` values; no completed real-device E2E is recorded here. Treat deployment and release readiness as pending until those flows and operational checks are evidenced.

## Documentation

- [Current development status and readiness](Docs/DEVELOPMENT_IMPLEMENTATION_AUDIT_2026-12-06.md)
- [CI handoff and latest workflow evidence](Docs/CODEX_HANDOFF.md)
- [Security audit findings](SECURITY_AUDIT_REPORT.md)
- [Security remediation plan](SECURITY_REMEDIATION_PLAN.md)
- [Implementation roadmap](Docs/SANOVABASE_IMPLEMENTATION_ROADMAP.md)
- [Canonical product specification](Docs/SANOVABASE_CANONICAL_SPEC.md)
- [Free Trial policy and implementation status](Docs/FREE_TRIAL_POLICY.md)
- [TDLib Android build lock](Docs/TDLIB_ANDROID_BUILD_LOCK.md)

Older dated status and audit documents are historical snapshots. Use the current development audit and handoff for present-day status.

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
