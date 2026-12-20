# Sanovabase Flutter client

The Flutter client targets Android, iOS, Windows, and macOS. A platform scaffold alone does not prove that a native build or runtime integration is ready.

The implemented client boundaries include Telegram OIDC/PKCE authentication, Device Key and DPoP flows, secure storage, subscription and payment views, text and voice-translation orchestration, local chat state, and explicit Unlink/Revoke behavior. The default entry point validates `dart-define` configuration, loads or creates the TDLib encryption key through secure storage, prepares local TDLib directories, and composes the concrete TDLib adapter with browser/deep-link, recording, backend, and UI components. Missing configuration or a missing native TDLib library fails safely; the app does not substitute demo data.

## Sign-in and first-run onboarding

Telegram phone/QR authorization creates the local TDLib session and remains on the device. Once that succeeds, a new installation automatically continues to Telegram Login OIDC in the browser to link the same Telegram identity to Sanovabase services. This is one guided onboarding flow with two protocol steps; OIDC is not deferred to an unexplained toolbar action. The app-language picker remains available on the OIDC step. The client checks that the OIDC identity matches the local TDLib account before creating a backend device session. If the user cancels or backend linking fails, the local Telegram chat client remains usable; the backend-link step can be started again from the connected app. The one-time onboarding prompt is recorded locally so cancellation does not cause a prompt loop on every launch.

## Runtime configuration

Provide these values through `--dart-define`; do not hard-code provider credentials:

- `SANOVABASE_TELEGRAM_API_ID`
- `SANOVABASE_TELEGRAM_API_HASH`
- `SANOVABASE_BACKEND_URL` (HTTPS in production; loopback HTTP only for local development)
- `SANOVABASE_REDIRECT_URL` when the callback differs from `sanovabase://auth/callback`

`--dart-define` values are compile-time inputs. Setting similarly named PowerShell environment variables is not enough: pass the API ID/hash to each `flutter run` or `flutter build` command that needs them. Do not paste API hashes, OTPs, or session data into logs, screenshots, or support messages.

## Application language localization

The app defaults to English (`en`) and stores the selected language on the device. The language picker is available on the Telegram authorization screen and in Settings. UI messages live in `lib/l10n/app_<locale>.arb`; Flutter generates the typed lookup API under `lib/src/l10n/generated/` from `l10n.yaml`.

To add another language, add its ARB file using `app_<locale>.arb`, translate the message keys from `app_en.arb`, and add its native display name plus `Locale` mapping to `ApplicationLanguageController.languages`. Then run:

```powershell
..\..\.tools\flutter\bin\flutter.bat --no-version-check gen-l10n
```

For a region-specific language, include a base language ARB as the generator fallback when required. Keep distinct variants such as `zh-cn`, `zh-hk`, and `zh-tw` mapped to their own country-specific `Locale` values.

## Run on Windows

For the normal local run, use the repository launcher. It discovers Visual
Studio 2026/v145, prepares the verified TDLib and Telegram Calls artifacts,
provides NuGet for the Windows plugins, and prompts for the Telegram API ID and
API Hash without writing them to a project file:

```powershell
Set-Location 'F:\Telegram Core\apps\client'
& .\tool\run_windows.ps1
```

Use `& .\tool\run_windows.ps1 -Clean` only after changing the Visual Studio
generator or when the generated CMake tree is known to be stale. The launcher
uses only F: drive defaults and honors the three `SANOVABASE_*_DIR` environment
variables when you need to override an artifact location.

Windows builds require the official TDLib Windows x64 artifact. Download the artifact from a successful [Flutter Windows build](https://github.com/SanjiDewe/TG-Translator/actions/workflows/flutter-windows.yml), extract it, and set `SANOVABASE_TDLIB_DIR` to the directory that directly contains `tdjson.dll`, `libssl-3-x64.dll`, `libcrypto-3-x64.dll`, and exactly one zlib DLL (`zlib*.dll` or `libz.dll`). The DLL directory must be available on each run; the CMake build intentionally has no machine-specific default path.

From a new PowerShell window, run:

```powershell
Set-Location 'F:\Telegram Core\apps\client'
$env:SANOVABASE_TDLIB_DIR = 'F:\path\to\extracted\tdlib-package'
$telegramApiId = Read-Host 'Telegram API ID'
$telegramApiHash = Read-Host 'Telegram API Hash'

& ..\..\.tools\flutter\bin\flutter.bat --no-version-check run -d windows `
  --dart-define=SANOVABASE_BACKEND_URL=https://tg.sanovabase.com `
  --dart-define=SANOVABASE_CLIENT_ENVIRONMENT=production `
  --dart-define="SANOVABASE_TELEGRAM_API_ID=$telegramApiId" `
  --dart-define="SANOVABASE_TELEGRAM_API_HASH=$telegramApiHash"
```

Replace the TDLib path with the actual extracted directory. Obtain the Telegram API ID/hash from the Telegram developer portal; they are not the Admin Bot credentials. Re-enter both values whenever you start a new Flutter process because `dart-define` values are not persisted by PowerShell. First launch compiles the Windows app and can take several minutes. Once the window opens, the app should proceed from TDLib initialization to its Telegram authorization screen. A blank or stuck initialization screen is not a successful login; check the terminal for a non-secret error and confirm the DLL directory and both compile-time values.

For the verified Calls Release build, use
[`windows/cmake/build_windows_v145.ps1`](windows/cmake/build_windows_v145.ps1).
The standard Flutter CLI currently selects the older VS2022/v143 installation
on this machine; the script explicitly discovers VS2026/v145, validates the
configured Ninja cache, and refuses a toolchain fallback.

After Telegram authorization succeeds, first-run onboarding opens the Sanovabase OIDC sign-in in the system browser. Approve the same Telegram account used in TDLib; the app verifies that both identities match before linking the backend session.

The application stores its TDLib session and database locally. Closing/reopening should reuse the local authorization session when TDLib login has completed; do not delete app data to troubleshoot unless you intentionally want to erase that local session.

## Local verification

From `apps/client`, use the repository-local Flutter SDK:

```powershell
..\..\.tools\flutter\bin\flutter.bat analyze --no-pub
..\..\.tools\flutter\bin\flutter.bat test
..\..\.tools\flutter\bin\dart.bat format --output=none --set-exit-if-changed lib test
```

## Android CI and Firebase Test Lab

The supported Android native packaging path is the GitHub Actions workflow
`.github/workflows/tdlib-android.yml`. It builds official TDLib libraries for
`arm64-v8a`, `armeabi-v7a`, and `x86_64`, preserves the universal APK before
the x86_64 emulator smoke test, and separately builds the instrumentation app
and test APKs. The workflow validates both `libflutter.so` and `libtdjson.so`
for the target ABIs; the native libraries are generated on CI and are not
expected in the tracked checkout.

The validated Android baseline is branch `Crossgram-AndroidTest-Firebase`, commit
`79cd181`, workflow run `49118199168`. Its artifact was tested on a physical
Pixel 8a (`akita`), Android API 34, with one passing test:
`Flutter FFI loads the packaged TDLib JSON C API`. This proves installation,
instrumentation startup, and ARM64 TDLib/Flutter loading for that scenario; it
does not prove Telegram account authorization, real message E2E, or release
readiness. See [`../../docs/ANDROID_FIREBASE_E2E_REPORT.md`](../../docs/ANDROID_FIREBASE_E2E_REPORT.md)
and [`../../docs/CODEX_HANDOFF.md`](../../docs/CODEX_HANDOFF.md).

Current platform and CI evidence is maintained in [`../../docs/CODEX_HANDOFF.md`](../../docs/CODEX_HANDOFF.md); Telegram feature coverage and remaining gaps are tracked in [`../../docs/SANOVABASE_TELEGRAM_CAPABILITY_GAP_MAP.md`](../../docs/SANOVABASE_TELEGRAM_CAPABILITY_GAP_MAP.md). The native TDLib workflow and its cache strategy are documented in [`../../docs/TDLIB_ANDROID_BUILD_LOCK.md`](../../docs/TDLIB_ANDROID_BUILD_LOCK.md).

## Apple CI and real-device status

Apple native, Flutter, simulator, and XCTest packaging validation passed in
[run 49237309223](https://github.com/SanjiDewe/Crossgram/actions/runs/49237309223)
at commit `5d14ea6`. The XCTest artifact is unsigned, so physical iOS and real
macOS testing remain **PENDING**. See
[`../../docs/APPLE_REAL_DEVICE_TEST_STATUS.md`](../../docs/APPLE_REAL_DEVICE_TEST_STATUS.md)
for signing prerequisites and the non-blocking test plan.
