# Crossgram Project Status

Updated: 14 December 2026 (Asia/Jakarta)

This is the English-language index for the current repository state. Historical
audits and superseded planning documents are kept locally under `docs/artifak/`
and are intentionally ignored by Git.

## Product and architecture

Crossgram is a Flutter Telegram client with optional Sanovabase AI features.
Telegram communication is provided by local TDLib sessions and native bridges.
Telegram databases, authorization keys, and session data remain on the user
device. Sanovabase backend services must not receive Telegram sessions or TDLib
authorization keys.

The supported client targets are Android, iOS, Windows, and macOS. Telegram
capabilities and permissions remain authoritative; application-specific backend
settings and Telegram-native settings are kept separate.

## Current verification status

### Android

The Android packaging workflow preserves a universal Flutter APK before the
x86_64 emulator smoke test, builds separate instrumentation APKs, and validates
`libflutter.so` and `libtdjson.so` for the target ABIs. The last completed
physical-device validation used Google Pixel 8a (`akita`), Android API 34, in
Firebase Test Lab project `crossgram-ee406`.

Run `49118199168` passed the TDLib native-loader instrumentation scenario. This
proves installation, instrumentation startup, and native loading for that
scenario. It does not prove Telegram login, real-account messaging, or release
readiness.

### Apple

The Apple native and Flutter build jobs passed in run `49225496614`. The current
workflow also packages an unsigned XCTest bundle for physical-device Firebase
execution. Run `49230934275` was the latest package-validation run observed when
this document was updated; its final result must be checked in GitHub Actions
before claiming that the Firebase XCTest artifact is ready. No iOS Firebase
device test is claimed here.

### Windows

The Calls Windows native build requires MSVC PlatformToolset v145. The dedicated
`windows/cmake/build_windows_v145.ps1` path discovers the v145 toolchain and
refuses a v143 fallback. The standard Flutter Windows command may still select
Visual Studio 2022/v143 if the Visual Studio 2026 CMake component is unavailable.

## Feature readiness boundary

The repository contains shared Flutter/TDLib implementations for chat history,
typing indicators, media, profiles, search, translation, settings, and related
Telegram-native interactions. Platform-specific build and runtime evidence is
still required for each target. Calls, stories, Telegram-native payments, Web
Apps, and secret chats remain subject to their documented capability and E2E
gates; contracts or UI models alone do not make them complete.

## Documentation map

- [CI handoff](CODEX_HANDOFF.md)
- [Android Firebase report](ANDROID_FIREBASE_E2E_REPORT.md)
- [Capability gap map](SANOVABASE_TELEGRAM_CAPABILITY_GAP_MAP.md)
- [Implementation roadmap](SANOVABASE_IMPLEMENTATION_ROADMAP.md)
- [Free Trial policy](FREE_TRIAL_POLICY.md)
- [Security audit](SECURITY_AUDIT_REPORT.md) and [remediation plan](SECURITY_REMEDIATION_PLAN.md)
- [TDLib Android build lock](TDLIB_ANDROID_BUILD_LOCK.md)

All active documentation in `docs/` is maintained in English. Files under
`docs/artifak/` are historical local records and are not part of the active
documentation set.
