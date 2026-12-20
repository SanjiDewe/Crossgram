# Telegram Calls Windows x64 — F: build contract

The Windows Calls DLL and its dependency cache are intentionally kept on the
`F:` volume. The repository does not contain a machine-specific path and the
CMake configuration refuses to use `PATH` fallback.

Validated local artifacts:

- Native DLL (source-driven bundle): `F:\TelegramCoreDeps\build-ninja-v145-flutter\sanovabase_calls_native\tg_calls_native.dll`
- WebRTC archive: `F:\TelegramCoreDeps\webrtc\2026-11-25-1\release\lib\webrtc.lib`
- MSVC runtime: `F:\Development\Microsoft\Microsoft Visual Studio 2026\18\community\VC\Redist\MSVC\14.52.37025\x64\Microsoft.VC145.CRT`
- Toolset: MSVC v145 / compiler and linker 19.52/14.52, `/MD`, x64

Before invoking Flutter Windows builds, set the three explicit inputs in the
same PowerShell session:

```powershell
$env:SANOVABASE_TDLIB_DIR = 'F:\path\to\verified\tdlib-runtime'
$env:SANOVABASE_CALLS_NATIVE_DIR = 'F:\TelegramCoreDeps\calls-build-msvc145'
$env:SANOVABASE_CALLS_RUNTIME_DIR = 'F:\Development\Microsoft\Microsoft Visual Studio 2026\18\community\VC\Redist\MSVC\14.52.37025\x64\Microsoft.VC145.CRT'
flutter build windows --release --no-pub
```

Because the installed Flutter tool currently selects VS2022/v143, the
repository provides a v145-locked runner for an already configured Ninja tree:

```powershell
Set-Location 'F:\Telegram Core'
& .\apps\client\windows\cmake\build_windows_v145.ps1 `
  -BuildDirectory 'F:\TelegramCoreDeps\build-ninja-v145-flutter' `
  -TdlibDirectory 'F:\TelegramCoreDeps\build-quarantine\apps-client-x64-20261211\runner\Release' `
  -CallsNativeDirectory 'F:\TelegramCoreDeps\calls-build-msvc145' `
  -CallsRuntimeDirectory 'F:\Development\Microsoft\Microsoft Visual Studio 2026\18\community\VC\Redist\MSVC\14.52.37025\x64\Microsoft.VC145.CRT'
```

For a clean native Calls rebuild from the pinned repository source, the same
script supports `-BuildNativeCalls`. It configures the CMake target
`sanovabase_telegram_calls`, compiles the selected tgcalls sources, links the
locked WebRTC archive, and packages the resulting DLL automatically:

```powershell
& .\apps\client\windows\cmake\build_windows_v145.ps1 `
  -BuildDirectory 'F:\TelegramCoreDeps\build-ninja-v145-flutter' `
  -TdlibDirectory 'F:\TelegramCoreDeps\build-quarantine\apps-client-x64-20261211\runner\Release' `
  -CallsRuntimeDirectory 'F:\Development\Microsoft\Microsoft Visual Studio 2026\18\community\VC\Redist\MSVC\14.52.37025\x64\Microsoft.VC145.CRT' `
  -BuildNativeCalls `
  -CallsSourceDirectory 'F:\Telegram Core\apps\client\windows\native' `
  -WebRtcRoot 'F:\TelegramCoreDeps\webrtc\2026-11-25-1' `
  -RnnoiseRoot 'F:\TelegramCoreDeps\calls-deps\unigram-rnnoise\Telegram.Native.Calls\rnnoise' `
  -ZlibRoot 'F:\TelegramCoreDeps\calls-deps\zlib' `
  -RnnoiseLibrary 'F:\TelegramCoreDeps\calls-deps\build-msvc145\rnnoise\rnnoise.lib' `
  -ZlibLibrary 'F:\TelegramCoreDeps\calls-deps\build-msvc145\zlib\zlib.lib'
```

The native CMake path was verified with 56/56 native build steps and a
successful DLL link. The normal prebuilt-artifact mode remains available for
incremental builds and distribution packaging.

The script discovers VS2026/v145 with `vswhere`, imports its x64
`VsDevCmd.bat`, rejects a non-v145 compiler/linker or non-Ninja cache, validates
the TDLib/Calls/runtime inputs, and invokes Ninja. In source-driven mode it
also validates the tgcalls/WebRTC/rnnoise/zlib inputs before configuring the
native target. It does not modify or uninstall VS2022 and does not rebuild
WebRTC.

`SANOVABASE_TDLIB_DIR` is deliberately not guessed: a verified TDLib runtime
must be supplied by the owner. CMake validates `tdjson.dll`, OpenSSL, zlib,
the Calls DLL, and all three v145 runtime DLLs before configuration proceeds.

The generated bundle contains `tg_calls_native.dll` and
`flutter_local_notifications_windows.dll` beside the Flutter executable, so
Dart FFI opens bundled libraries and does not depend on `F:` or `PATH` at
runtime.

This proves packaging and native loading only. A two-account real Telegram
voice call remains required before Calls can be declared end-to-end complete.

## Current build evidence

Direct CMake/Ninja configuration on `F:` succeeds with compiler
`19.52.37032.0` and the v145 developer environment. The Flutter CLI itself
still detects Visual Studio 2022, so it is not used as evidence of a v145
build. The v145 guard in `windows/CMakeLists.txt` rejects that fallback.

The direct full Flutter bundle build initially stopped in the unrelated
`flutter_local_notifications_windows` plugin because ATL was missing from the
v145 installation. `VC\Tools\MSVC\14.52.37025\atlmfc\include\atlbase.h` is now
present and verified. A complete Debug bundle subsequently built successfully
with 21/21 Ninja targets, including all Windows plugins and the Flutter runner.

The original Release-only blocker was Dart AOT snapshot generation in
`flutter_local_notifications_windows`:

```text
Unexpected object (Class with illegal cid, full-aot): NativeLaunchDetails
Dart snapshot generator failed with exit code -1073740791
```

The repository now uses a provenance-preserving local 4.0.1 fork under
`third_party/flutter_local_notifications_windows`. Its FFI boundary uses
primitive fields/pointers rather than by-value Dart `ffi.Struct` values, and
uses `ffi.Uint32` for Windows `unsigned int`. This removes the AOT failure
without changing notification behavior.

The Release bundle now builds successfully with 65/65 Ninja targets.

After the Calls UI/coordinator lifecycle changes, the same v145-configured
Ninja tree rebuilt the final runner successfully with `21/21` targets. A
direct `flutter build windows` invocation was intentionally rejected by the
repository guard because this Flutter installation selected Visual Studio 2022
`v143`; it was not allowed to silently fall back. The accepted build path is
the VS2026 `VsDevCmd.bat -arch=x64 -host_arch=x64` environment followed by
Ninja, which selected `cl.exe 19.52.37032` and the matching SDK include/lib
environment.

The local notification fork retains package version `4.0.1` and its upstream
`LICENSE`; only the Windows FFI ABI boundary is patched. The Dart Calls layer
now maps TDLib `callStateReady` descriptors and two-way signaling through
`TelegramCallsCoordinator`, with one native handle per TDLib call id.

## Verified Release bundle

Output: `F:\TelegramCoreDeps\build-ninja-v145-flutter\runner`

- `sanovabase_client.exe` generated successfully.
- `tg_calls_native.dll`, the notification FFI DLL, TDLib, OpenSSL, `libz.dll`,
  and v145 CRT DLLs are present beside the executable.
- In source-driven mode, the packaged Calls DLL is generated by the CMake
  target at `F:\TelegramCoreDeps\build-ninja-v145-flutter\sanovabase_calls_native\tg_calls_native.dll`;
  it is not silently substituted with the older prebuilt artifact.
- `dumpbin /headers` reports x64 (`8664`); `dumpbin /exports` reports all ten
  `tg_calls_*` C ABI exports.
- In-memory `LoadLibrary` succeeded for Calls, notification FFI, and TDLib.
- Calls symbols resolved; the packaged DLL smoke test called
  `tg_calls_engine_init()` and received `0`, then called
  `tg_calls_engine_shutdown()` successfully.
- The packaged executable started successfully for six seconds and exited
  cleanly when stopped by the verifier.
- The native Calls verifier now passes with exit code 0 after the bridge
  teardown fix: all ten exports resolve, engine initialization succeeds,
  the callback table is accepted from a worker-thread-safe harness, audio
  controls return success, invalid handles are rejected, create/destroy
  completes, and shutdown completes without an unload-time access violation.
- The source-driven CMake mode was verified separately: it compiled and linked
  `sanovabase_telegram_calls` from the pinned tgcalls checkout and the locked
  WebRTC archive, then the runner target packaged that generated DLL.
- The final packaged Calls DLL is x64 (`8664`), loads with all bundled TDLib,
  OpenSSL, zlib, notification, and v145 CRT dependencies, and has SHA-256
  `27A6A3CF6C78E6B5DFAF9FDA6ACA5077AF1260A0ED7AC37F68BA731EDA172F1E`.
- TDLib client tests: `44/44 passed`, including call signaling update mapping.
- Full Flutter test suite: `266/266 passed`.
- `flutter analyze --no-pub`: no issues found.
- Chat UI exposes a Calls header action for supported private chats; an
  incoming pending call is handled by a process-level overlay using the same
  TDLib protocol contract; accept/reject, mute/unmute, and end-call actions are
  coordinator-backed. This is UI/lifecycle readiness only; it does not claim
  media connectivity.

The build is native/package readiness evidence only. It does not prove a
two-account Telegram voice call.

## CI boundary

The GitHub Windows workflow does not commit or upload the locally verified
WebRTC archive, rnnoise/zlib static libraries, or the v145 CRT. It therefore
sets `SANOVABASE_DISABLE_CALLS=1` for the Flutter/TDLib packaging job while
still checking the pinned tgcalls revision and WebRTC SHA-512 lock. This is an
explicit dependency boundary, not a dummy Calls implementation. The native
Calls target remains required for the local v145 build documented above, and
the bundle verifier is the evidence gate for that target.
