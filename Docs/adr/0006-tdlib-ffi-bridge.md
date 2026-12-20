# ADR 0006: TDLib bridge through Dart FFI

- Status: Accepted. Android and Apple TDLib integration workflows have successful CI evidence; see [`CODEX_HANDOFF.md`](../CODEX_HANDOFF.md) for exact run IDs, commit SHAs, and the distinction between hosted CI and device E2E. The current Android checkpoint also passed one native-loader instrumentation test on physical Pixel 8a/API 34. Windows local runtime still requires a TDLib DLL artifact and valid Telegram API ID/hash values.
- Date: 2026-11-29

## Context

Sanovabase targets Android, iOS, Windows, and macOS while TDLib databases, auth
keys, and sessions must remain local. A platform-channel implementation would
duplicate command/update mapping in Kotlin, Swift, C++, and Objective-C/Swift.

TDLib exposes a stable JSON C API suitable for a narrow FFI boundary. Current
upstream documentation marks `td_json_client_*` as the old interface that will be
removed in TDLib 2.0.0. The current process-wide interface is
`td_create_client_id`, `td_send`, `td_receive`, and `td_execute`.

## Decision

- Product and presentation code depend only on `TelegramClientPort` and Dart
  domain values.
- Implement one Dart FFI adapter over the current TDLib JSON C API
  (`td_create_client_id`, `td_send`, `td_receive`, and `td_execute`); do not add
  new dependencies on the legacy `td_json_client_*` symbols.
- Keep JSON decoding, update reduction, request correlation, deduplication, and
  idempotent send reconciliation in Dart packages shared by all four platforms.
- Package/link the TDLib native library independently per platform: Android ABI
  libraries, an iOS static/XCFramework-compatible artifact, Windows DLL, and
  macOS dynamic/static framework as supported by the verified build pipeline.
- Never expose the TDLib database encryption key, auth state, OTP, password, or
  raw session to the backend.
- `close()` only stops the local client process and preserves Telegram login.
  Destructive unlink uses a separate operation that verifies database, encryption
  key, and cache deletion independently.
- Do not choose an unofficial high-level TDLib Flutter wrapper as the core
  dependency until its release cadence, binary provenance, ABI coverage, and all
  four target builds have been audited.

## Consequences

- One product-layer implementation serves four platforms while native packaging
  remains explicit and testable.
- FFI calls and `receive` polling must run off the UI isolate where necessary.
- The current Dart port and contract tests do not prove Telegram login, live
  send/receive, or device behavior. Windows compilation, packaging, export
  validation, and process-level native module loading are verified separately.
- Windows official TDLib x64 build, Flutter debug packaging, dependency
  validation, and runtime loading are verified locally. GitHub run
  [47118272086](https://github.com/SanjiDewe/TG-Translator/actions/runs/47118272086)
  failed on old commit `db06341`: its workflow hardcoded `zlib1.dll`, while the
  runner's vcpkg package supplied `libz.dll`. The current local workflow resolves
  both supported names and preserves the filename imported by `tdjson.dll`.
- Android source build and APK validation are configured for Ubuntu. On checkpoint
  `5972377`, Flutter Android passed but the TDLib ARM64 job received a runner
  shutdown signal at `[611/612]` and exited `143`; secondary ABI and APK
  packaging were skipped, and no `.so` artifact was produced. The log does not
  establish the shutdown initiator. Apple source
  build, XCFramework packaging, simulator build, and macOS build are configured
  for hosted macOS/Xcode. Windows CI passed TDLib staging and Flutter bundle
  packaging; Apple remains in its native multi-slice build step. Missing physical
  Apple devices blocks device E2E only, not hosted development builds.
