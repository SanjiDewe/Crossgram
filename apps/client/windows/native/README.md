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
`develop` branch. This pin is source provenance only; it is not yet a complete
Flutter integration.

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

The native bridge still needs to expose, at minimum:

- call descriptor conversion from TDLib `callStateReady`
- tgcalls protocol version negotiation
- Telegram reflector/STUN/TURN server conversion
- 256-byte encryption key ownership without logging
- signaling bytes from tgcalls back to TDLib `sendCallSignalingData`
- signaling bytes from TDLib `updateNewCallSignalingData` into tgcalls
- state, mute, speaker, audio route, error, reconnect, and teardown events

Compilation of this submodule alone does not prove Calls support. The first
completion gate remains a two-account Windows x64 voice call with microphone
and speaker, including hang-up and resource-release verification.
