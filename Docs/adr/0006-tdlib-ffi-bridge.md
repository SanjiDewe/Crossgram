# ADR 0006: TDLib bridge through Dart FFI

- Status: Accepted architecture; Windows TDLib native packaging verified, Android/Apple artifacts pending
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
- Android SDK/NDK are available, but the official TDLib Android build recipe also
  requires a Unix build environment plus Bash, CMake, Ninja, PHP, Perl, gperf, and
  a C++ compiler. This host currently has no WSL distribution or Docker and those
  build tools are absent on this Windows host. Windows packaging is verified;
  Android remains pending the Ubuntu CI artifact, and Apple packaging remains
  blocked by the absence of macOS/Xcode and Apple devices.
