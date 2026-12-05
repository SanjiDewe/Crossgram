# Sanovabase Flutter client

The Flutter client targets Android, iOS, Windows, and macOS. A platform scaffold alone does not prove that a native build or runtime integration is ready.

The implemented client boundaries include Telegram OIDC/PKCE authentication, Device Key and DPoP flows, secure storage, subscription and payment views, text and voice-translation orchestration, local chat state, and explicit Unlink/Revoke behavior. The default entry point validates `dart-define` configuration, loads or creates the TDLib encryption key through secure storage, prepares local TDLib directories, and composes the concrete TDLib adapter with browser/deep-link, recording, backend, and UI components. Missing configuration or a missing native TDLib library fails safely; the app does not substitute demo data.

## Runtime configuration

Provide these values through `--dart-define`; do not hard-code provider credentials:

- `SANOVABASE_TELEGRAM_API_ID`
- `SANOVABASE_TELEGRAM_API_HASH`
- `SANOVABASE_BACKEND_URL` (HTTPS in production; loopback HTTP only for local development)
- `SANOVABASE_REDIRECT_URL` when the callback differs from `sanovabase://auth/callback`

## Local verification

From `apps/client`, use the repository-local Flutter SDK:

```powershell
..\..\.tools\flutter\bin\flutter.bat analyze --no-pub
..\..\.tools\flutter\bin\flutter.bat test
..\..\.tools\flutter\bin\dart.bat format --output=none --set-exit-if-changed lib test
```

The current platform and CI evidence is maintained in [`../../Docs/DEVELOPMENT_IMPLEMENTATION_AUDIT_2026-12-05.md`](../../Docs/DEVELOPMENT_IMPLEMENTATION_AUDIT_2026-12-05.md). The native TDLib workflow and its cache strategy are documented in [`../../Docs/TDLIB_ANDROID_BUILD_LOCK.md`](../../Docs/TDLIB_ANDROID_BUILD_LOCK.md).
