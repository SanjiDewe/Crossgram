# Windows Calls native layer

This directory contains the Windows x64 native dependency boundary for
Telegram Calls. It is deliberately separate from the TDLib JSON artifact:

```text
TDLib tdjson.dll -> Dart JSON FFI -> call signaling/domain updates
tgcalls + WebRTC -> native Calls bridge -> microphone/speaker/camera
```

## Pinned source

- `tgcalls` submodule: `690e8150f36ce6d7144cc11aa12217a31f1f3e5d`
- Upstream: <https://github.com/TelegramMessenger/tgcalls>
- License: LGPL-3.0

The selected commit is the same commit currently referenced by the Unigram
`develop` branch. It is compiled by the Windows CMake target and exposed to
Flutter through the packaged C ABI/FFI boundary; real media interoperability
still requires the two-account E2E gate.

## WebRTC build contract

The Windows Calls bridge requires a WebRTC static library and headers built for
the exact target triplet. The reference implementation is Unigram's build:

- source fork: <https://github.com/UnigramDev/webrtc-uwp>
- target: Windows x64 first
- UWP triplet: `x64-uwp`
- desktop triplet: `x64-windows`
- package mode: static library
- headers, release library, and debug library are separate archives
- every archive must be SHA-512 verified before use

The Flutter build must receive the verified WebRTC package through an explicit
native build input (for example `SANOVABASE_WEBRTC_ROOT`). It must not silently
fall back to system WebRTC headers or a generic `flutter_webrtc` package.

## Integration boundary

The current readiness bridge is implemented in
`telegram_calls_bridge.{h,cpp}`. It exposes:

- call descriptor conversion from TDLib `callStateReady`
- tgcalls protocol version negotiation
- Telegram reflector/STUN/TURN server conversion
- 256-byte encryption key ownership without logging
- signaling bytes from tgcalls back to TDLib `sendCallSignalingData`
- signaling bytes from TDLib `updateNewCallSignalingData` into tgcalls
- state, signal bars, audio level, remote media/battery/aspect ratio, mute,
  output ducking/gain, speaker/audio route, error, reconnect, and teardown
  events

The bridge translation unit has been compiled and linked against the verified
WebRTC archive and the pinned tgcalls source with MSVC v145 x64. The resulting
DLL is packaged beside the Flutter runner and loaded through the Windows Dart
FFI path. See
[`docs/TELEGRAM_CALLS_WINDOWS_X64_READINESS.md`](../../../docs/TELEGRAM_CALLS_WINDOWS_X64_READINESS.md)
for the exact archive hashes, build command, and remaining gates.

Windows packaging also requires `SANOVABASE_WINDOWS_DLL_MANIFEST`, an external
JSON manifest containing SHA-256 values for the packaged native DLLs:

```json
{
  "files": [
    { "name": "tdjson.dll", "sha256": "<64 lowercase hex characters>" },
    { "name": "tg_calls_native.dll", "sha256": "<64 lowercase hex characters>" }
  ]
}
```

The post-build validator hashes the files after they are copied beside the
runner and fails on mismatch. A manifest entry may also set
`"requireAuthenticode": true`; in that case the embedded Windows signature
must validate. Release builds should use a trusted, externally supplied
manifest rather than generating expected hashes from the same output directory.

The parent Windows CMake project also exposes the source-driven target
`sanovabase_telegram_calls`. Set `SANOVABASE_BUILD_CALLS_NATIVE=1` and provide
the explicit WebRTC, rnnoise, and zlib roots/libraries; the v145 build script
configures and builds it before packaging. This keeps the verified prebuilt DLL
mode available while removing the need for a manual linker command.

Compilation of this submodule alone does not prove Calls support. The first
completion gate remains a two-account Windows x64 voice call with microphone
and speaker, including hang-up and resource-release verification.
