# Telegram Calls: Windows x64 Native Bridge Readiness

Date: 2026-12-11  
Branch: `codex/telegram-native-features`

This document records the implementation evidence for the first native Calls
slice. It does not claim that a voice call is complete: that claim requires a
two-account real-device voice call.

## Current result

The subsequent link-stage audit is recorded in
[`TELEGRAM_CALLS_WINDOWS_X64_LINKING.md`](TELEGRAM_CALLS_WINDOWS_X64_LINKING.md).
The bridge and tgcalls source now compile and link together with the supplied
WebRTC archive using the installed MSVC v145 runtime.

| Area | Result | Evidence |
|---|---|---|
| TDLib signaling | Available | `TdJsonTelegramClient`, `updateCall`, `updateNewCallSignalingData`, `sendCallSignalingData` |
| tgcalls source | Pinned and inspected | `apps/client/windows/native/tgcalls`, commit `690e8150f36ce6d7144cc11aa12217a31f1f3e5d` |
| WebRTC headers | Verified | Unigram/WinRTC archive, SHA-512 below, `REVISION` `6408c6fa21a8333a8a79d995db830a8d3cec4e41` |
| WebRTC Windows x64 library | Verified | static `webrtc.lib`, COFF machine `8664` (`x64`) |
| C ABI bridge source | Implemented | `apps/client/windows/native/telegram_calls_bridge.{h,cpp}` |
| Bridge compilation | Passed | MSVC 14.52.37032 x64, C++20; native DLL linked |
| Flutter FFI loading | Implemented | `telegram_calls_ffi.dart` opens the bundled DLL on Windows |
| Native link/package | Passed for Release | WebRTC archive and tgcalls link with v145; release bundle contains DLL/runtime dependencies |
| CMake source-driven native build | Passed | `sanovabase_telegram_calls` target; 56/56 native steps; runner packages generated DLL |
| Native lifecycle smoke test | Passed | 10 exports, callback table, engine init, invalid-handle rejection, audio controls, create/destroy, and shutdown; exit code 0 |
| Two-account voice call | Not run | no completion claim |

## WebRTC provenance and verification

The source of the package is the same build path used by Unigram:

- source fork: <https://github.com/UnigramDev/webrtc-uwp>
- release: `webrtc-2026-11-25-1`
- license recorded by the upstream port: BSD-3-Clause
- package mode: static library
- target: `x64-windows`
- pinned tgcalls build note: the pinned tgcalls commit declares WebRTC M159

The archives were downloaded to a temporary audit directory, not committed to
the repository. The lock record is
[`apps/client/windows/native/webrtc-lock.json`](../apps/client/windows/native/webrtc-lock.json).

| Archive | SHA-512 |
|---|---|
| headers | `e69645001c76732a44e14a9b16f69980d04f20e8841e7853298f866c74de5ae7cd91ed5496d103fff3c5a6d5323633f8875f7408614b0c594ee23a95d1a108db` |
| release x64 Windows | `38cce13160d93fd2a16bc5ce68c894f6f3f773d65b7d7845d4a21830259c37f9055441c88202ffeabf37d73b14a954b9634291af702b3f1ebbfaa23a441777ac` |

The headers archive contains `LICENSE` and `REVISION`. The release archive
contains `release/lib/webrtc.lib`; it contains no DLL. `dumpbin /headers`
reported `8664 machine (x64)`, and `lib /list` showed WebRTC peer-connection,
call, audio, and media object members. Therefore checksum, provenance, archive
contents, and architecture all agree; checksum alone was not used as proof.

The WebRTC static archive still brings normal Windows linker/runtime
obligations. It is not a self-contained Flutter plugin and must be linked with
the complete tgcalls/WebRTC dependency graph and the required Windows system
libraries.

## tgcalls API audit

The wrapper is based on the pinned source header, not an assumed API:

- `tgcalls::Meta::Create(version, Descriptor&&)` creates the engine.
- `tgcalls::Register<InstanceV2Impl>()`, `InstanceV2ReferenceImpl`, and
  `InstanceV2CompatImpl` register the available versions.
- `Descriptor::EncryptionKey` requires exactly 256 bytes and an outgoing flag.
- `Descriptor::endpoints` carries Telegram reflector endpoints, including
  IPv4/IPv6, relay type, ID, and the 16-byte peer tag.
- `Descriptor::rtcServers` carries WebRTC STUN/TURN servers, credentials,
  TCP mode, and TURN capability.
- `stateUpdated` and `signalingDataEmitted` are used for state and two-way
  signaling. `audioLevelUpdated` is forwarded to the C ABI.
- `signalBarsUpdated`, `remoteMediaStateUpdated`,
  `remoteBatteryLevelIsLowUpdated`, and
  `remotePrefferedAspectRatioUpdated` are also forwarded through the C ABI and
  Dart FFI, following the pinned `Instance.h` callback order.
- `setMuteMicrophone`, `setAudioInputDevice`,
  `setAudioOutputDevice`, `setAudioOutputDuckingEnabled`, and
  `setAudioOutputGainControlEnabled` are exposed through the bridge.
- `stop(FinalState callback)` is the tgcalls teardown primitive.

The bridge correctly separates TDLib `callServerTypeTelegramReflector` into
`Endpoint` and `callServerTypeWebrtc` into `RtcServer`. This distinction is
required: putting every TDLib server into `RtcServer` would lose Telegram
reflector peer tags and relay semantics.

## Stable C ABI

`telegram_calls_bridge.h` is intentionally C-compatible so Dart FFI does not
depend on C++ name mangling or STL ownership. Pointer ownership is borrowed for
the duration of each call. Callback payloads are valid only during the
callback; the Dart/native consumer must copy signaling bytes if it needs to
retain them. Callbacks may arrive from tgcalls worker threads and must be
marshaled before touching Flutter UI state.

The ABI covers:

1. engine init/shutdown;
2. create/destroy with protocol, servers, key, and device IDs;
3. incoming signaling bytes into tgcalls;
4. outgoing signaling bytes from tgcalls;
5. state, signal-bars, audio level, remote media/battery/aspect-ratio, and
   error callbacks;
6. mute, input/output device selection, output ducking, and gain control.

The call ID remains owned by the Dart/TDLib layer. A native handle is created
per TDLib call, so signaling must be routed by the Dart layer using the same
TDLib `call.id`; the bridge does not infer or rewrite call IDs.

## TDLib mapping

The existing Dart mapping supplies:

- `call.id`, outgoing direction, protocol versions/layers;
- `callStateReady` encryption key and server list;
- Telegram reflector peer tags and TCP flag;
- WebRTC username/password and STUN/TURN capability;
- `updateNewCallSignalingData` to the native receive function;
- native emitted signaling data back to `sendCallSignalingData`.

The key is copied into tgcalls-owned storage and is never logged. The native
bridge rejects a descriptor unless the key is exactly 256 bytes and rejects a
non-16-byte reflector peer tag. Unknown server kinds are not silently coerced.

The Windows Dart FFI now copies the TDLib protocol, library versions,
reflector/RTC servers, encryption key, call direction, and custom parameters
into the native descriptor. `TelegramCallsCoordinator` owns one native handle
per TDLib `call.id`, forwards native signaling back through
`sendCallSignalingData`, forwards `updateNewCallSignalingData` into the native
handle, and disposes the handle on terminal call states or application close.

## Build and test evidence

The bridge translation unit was compiled with:

```text
MSVC 14.52.37032, Hostx64\x64
/std:c++20 /EHsc /W4 /DWEBRTC_WIN /DTGCALLS_UWP_DESKTOP
```

Include inputs were the verified WebRTC headers and the pinned tgcalls source.
Compilation and linking were completed with MSVC v145/14.52 and `/MD` using
the verified WebRTC archive. The resulting DLL was loaded successfully by a
native smoke test. The first smoke run exposed an asynchronous tgcalls
`stop()` lifetime issue during DLL unload; `tg_calls_destroy` now waits for the
tgcalls stop completion before releasing the instance. The rebuilt DLL and
packaged runner pass the lifecycle smoke test with exit code 0. This is still
not evidence of a real two-account call.

Remaining verification gates:

1. run native bridge signaling tests with the full descriptor;
2. run TDLib-to-native integration tests with two independent call IDs;
3. run a two-account Windows x64 real voice call, then hang up and verify
   microphone/speaker resource release.

The chat header now exposes the coordinator-backed call action for private
user chats and reflects TDLib call states in its tooltip/status label. A
process-level incoming-call surface uses `acceptCall`/`discardCall`, so it is
not dependent on the selected chat. The same surface exposes native mute and
TDLib end-call controls. Call duration, device picker, and reconnect UX still
require the real two-account flow to be exercised and are not claimed complete
here.

The owner-run manual gate is documented in
[`TELEGRAM_CALLS_WINDOWS_X64_E2E_CHECKLIST.md`](../docs/TELEGRAM_CALLS_WINDOWS_X64_E2E_CHECKLIST.md).

## Platform status

This artifact is Windows x64 only. It does not prove Android, iOS, or macOS
compatibility. Those platforms require their own tgcalls/WebRTC builds, native
audio/session bridges, packaging, permissions, and real-device tests. The
cross-platform boundary is described in
[`docs/adr/0008-telegram-calls-cross-platform-engine.md`](adr/0008-telegram-calls-cross-platform-engine.md).

## Final readiness classification

**Already available and usable:** TDLib call signaling; pinned tgcalls source;
verified Windows x64 WebRTC headers/static archive; compilable native bridge
translation unit.

**Available and locally linked:** the CMake target
`sanovabase_telegram_calls` produces
`F:\TelegramCoreDeps\build-ninja-v145-flutter\sanovabase_calls_native\tg_calls_native.dll`
from the pinned tgcalls source and verified WebRTC archive; the Flutter project
packages that target and loads it through the Windows FFI path.

**Verified locally:** the Flutter Release bundle builds with explicit F:
dependency inputs, includes both Calls and notification FFI DLLs, loads TDLib
and native Calls successfully, and starts the packaged executable.

**Still must be proven:** live signaling and media tests with a verified TDLib
runtime supplied through `SANOVABASE_TDLIB_DIR`.

**Not yet proven compatible:** runtime media interoperability and a
two-account real voice call. Calls must remain marked *not complete* until that
test passes.
