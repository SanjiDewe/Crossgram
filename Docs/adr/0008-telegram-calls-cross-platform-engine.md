# ADR 0008: Cross-platform Telegram Calls media engine boundary

## Status

Accepted for implementation planning. No native media dependency is added by
this ADR.

## Context

The client already builds TDLib and exposes its JSON C interface through
`apps/client/lib/src/telegram/infrastructure/td_json_ffi.dart`. The vendored
TDLib source contains `CallActor`, `CallManager`, `createCall`, `acceptCall`,
`sendCallSignalingData`, `discardCall`, `updateCall`, and
`updateNewCallSignalingData`. The Windows `tdjson.dll` contains TDLib call and
signaling symbols, but it does not contain `libtgvoip`, `tgcalls`, or a native
WebRTC media engine.

TDLib signaling is therefore not a media implementation. A successful call
requires a second native layer for microphone/speaker capture, encoding,
packet transport, encryption, routing, lifecycle, and platform permissions.
The Flutter client currently has no call-specific FFI, JNI, Objective-C/Swift
bridge, MethodChannel, EventChannel, or native call artifact.

## Evidence reviewed

### Repository and build evidence

- `.tools/tdlib-src/td/telegram/CallActor.cpp` and `CallManager.cpp` implement
  Telegram call state and signaling. They do not provide the local media
  engine.
- `.tools/tdlib-windows-x64/tdlib-package/tdjson.dll` is a Windows x64 TDLib
  binary. It exports the four JSON entry points used by the client and contains
  call signaling strings, but no `tgvoip` or `libtgvoip` symbols.
- `.github/workflows/flutter-windows.yml` packages only `tdjson.dll` and its
  OpenSSL/zlib dependencies.
- `.github/workflows/tdlib-android.yml` builds only `libtdjson.so` for
  `arm64-v8a`, `armeabi-v7a`, and `x86_64`.
- `.github/workflows/flutter-apple.yml` packages only
  `libtdjson.xcframework` for iOS, iOS Simulator, and macOS.
- `apps/client/pubspec.yaml` contains audio/video capture and playback
  packages, but no Telegram Calls or WebRTC native engine.
- No repository submodule, vendored directory, package-cache artifact, or
  platform runner contains a call media engine.

### Upstream engine evidence

- [`telegramdesktop/libtgvoip`](https://github.com/telegramdesktop/libtgvoip)
  is the official Telegram Desktop VoIP library repository. It is archived and
  licensed under the Unlicense. Its tree contains C++, Android, Xcode, CMake,
  and Windows/UWP build material. It is a legacy source candidate, not a
  ready-made Flutter binary and not a current artifact in this repository.
- [`TelegramMessenger/tgcalls`](https://github.com/TelegramMessenger/tgcalls)
  is the official Telegram Calls Library and is licensed under LGPL-3.0. Its
  current source tree contains Telegram/WebRTC call code and platform-specific
  directories. Its public build evidence is strongest for Android and Apple
  integrations; the Swift package explicitly excludes Android, iOS-specific,
  desktop, and UWP source from its macOS package target. It must not be
  treated as a drop-in Flutter plugin.
- Telegram's own Android source references `jni/tgcalls`, and Telegram-iOS
  references `TgVoipWebrtc/tgcalls` as submodules. This proves upstream usage,
  not compatibility with this client's TDLib JSON adapter.

### Unigram reference implementation

Unigram is the closest Windows reference for this application, but its
repository demonstrates why using TDLib alone is insufficient:

- [`Unigram/.gitmodules`](https://github.com/TelegramMessenger/Unigram/blob/develop/.gitmodules)
  declares separate `Libraries/tdlib` and `Libraries/tgcalls` submodules. They
  are not one combined TDLib binary.
- The repository contains a separate `Telegram.Native.Calls` project. This is
  the native bridge between the C++ call stack and the managed C#/WinRT
  application. It is not equivalent to the `tdjson.dll` interface.
- Unigram's [build documentation](https://github.com/TelegramMessenger/Unigram/blob/develop/Documentation/Build-instructions.md?plain=1)
  states that WebRTC backs calls and video chats. Its WebRTC binary is
  delivered as a vcpkg overlay port, built from
  [`UnigramDev/webrtc-uwp`](https://github.com/UnigramDev/webrtc-uwp), based on
  WinRTC, and checked against a SHA-512 recorded by the port.
- The same documentation builds TDLib separately as `tdjson.dll` for UWP and
  desktop Windows triplets. TDLib is the Telegram server/client communication
  layer; the call media stack is supplied by WebRTC/tgcalls and the native
  Calls project.
- Unigram can target x64 and ARM64 Windows variants, but this is achieved by
  building and packaging each native dependency for the target architecture.
  It is not achieved by exposing additional TDLib JSON calls.

The direct architectural comparison is:

```text
Unigram:
TDLib (tdjson.dll) -> C# TDLib projection
Telegram.Native.Calls -> tgcalls/WebRTC UWP -> Windows audio/video devices

This client today:
TDLib (tdjson.dll/libtdjson.so/Apple framework) -> Dart JSON FFI
                                                     -> no media engine
```

Therefore, “both applications use TDLib” proves that the signaling API can be
shared, but it does not provide the media engine, native ABI, audio-device
integration, or bridge required to make Calls work.

## Compatibility findings

### Windows x64

- TDLib signaling: available through `tdjson.dll`.
- `libtgvoip`: upstream has old Windows/UWP project material, but no current
  Windows x64 DLL is present here and no ABI contract for this Flutter client
  is defined.
- `tgcalls`: Unigram proves that a Windows implementation is possible, but it
  requires the separate `Telegram.Native.Calls` bridge and the Unigram-specific
  WebRTC UWP binary. No equivalent artifact or Flutter bridge is available in
  this repository.
- Flutter status: only TDLib JSON FFI is integrated.
- Decision: unsupported for Calls until a native Windows media build, bridge,
  and two-account test are available. Do not substitute generic `record` or
  `audioplayers` for the media engine.

### Android

- TDLib signaling: CI builds `libtdjson.so` for `arm64-v8a`, `armeabi-v7a`,
  and `x86_64`.
- `libtgvoip`: upstream has Android build files, but it is legacy and no
  Android `.so`, JNI wrapper, or Flutter plugin exists locally.
- `tgcalls`: upstream Telegram Android uses it with its own native/build
  integration. A Flutter integration still requires a JNI/C ABI boundary,
  audio focus/device handling, permissions, and signaling adapter.
- Flutter status: no call-specific Android channel or native library.
- Decision: best first candidate platform for a modern engine, but not yet
  supported by this application.

### iOS

- TDLib signaling: CI packages TDLib Apple artifacts, not a call engine.
- `libtgvoip`: upstream contains Xcode material, but no framework is present
  in this repository and no Swift/Objective-C bridge exists.
- `tgcalls`: Telegram-iOS uses a `TgVoipWebrtc/tgcalls` integration and
  separate WebRTC/native dependencies. Reusing it requires matching its build
  graph and license obligations; it cannot be inferred from TDLib availability.
- Flutter status: no call-specific iOS plugin, permission flow, audio session,
  or media callback bridge.
- Decision: technically plausible after native integration, but unverified.

### macOS

- TDLib signaling: CI packages a macOS slice of `libtdjson.xcframework`.
- `libtgvoip`: upstream has a macOS Xcode project, but the project is archived
  and no compiled framework is present locally.
- `tgcalls`: upstream exposes a macOS Swift package target and desktop source,
  but the target is not a Flutter plugin and does not connect to this TDLib
  instance automatically.
- Flutter status: only TDLib JSON FFI is integrated.
- Decision: plausible candidate for a later native adapter; no support claim
  until a signed/packaged framework and real-device/account test exist.

### Web and Linux

- No Telegram Calls native artifact or browser-compatible implementation is
  present in this repository.
- Browser WebRTC alone cannot implement Telegram Calls signaling, key exchange,
  Telegram server negotiation, and media encryption.
- Decision: out of the first support matrix.

## Decision

1. Treat TDLib signaling and the media engine as separate bounded components.
2. Do not select `libtgvoip` as the default engine. It is archived legacy
   source and its current-protocol/platform compatibility is not established.
3. Use the Unigram architecture as the Windows reference: TDLib remains the
   signaling/client layer, while `tgcalls` plus a platform WebRTC build is a
   separate media layer behind a native bridge. Keep `tgcalls` as the primary
   candidate for a modern implementation, subject to a source-pinned build
   audit, license review, and a compatibility spike against the exact TDLib
   call protocol used by this branch.
4. Define one engine-neutral Flutter boundary, `NativeCallsPort`, before
   adding platform binaries. The boundary must carry call state,
   server/protocol configuration, signaling bytes, encryption-material
   references, media-device events, quality/errors, mute/speaker state, and
   teardown completion. Secrets and raw key material must not be logged.
5. Build Calls in staged vertical slices. The first supported target is
   Windows x64 only:

   ```text
   Dart/Flutter UI and domain
       -> NativeCallsPort
       -> Windows C++/WinRT bridge
       -> tgcalls + WebRTC UWP/WinRTC-compatible build
       -> Windows audio/video devices
   ```

   This target requires a Windows x64 native artifact and a Flutter Windows
   bridge. It does not make the Windows binary reusable on Android, iOS, or
   macOS.

6. Add the remaining platforms as separate native implementations behind the
   same `NativeCallsPort`:

   - Android: `arm64-v8a`, `armeabi-v7a`, and `x86_64` artifacts, JNI bridge,
     Android audio focus, runtime permissions, and lifecycle handling.
   - iOS: device/simulator artifacts, Objective-C/Swift bridge,
     `AVAudioSession`, microphone/camera permissions, interruptions, and route
     changes.
   - macOS: macOS native artifact and Objective-C/Swift/C++ bridge with
     CoreAudio and microphone permission handling.

   These platforms cannot load the Windows x64 binary. Each requires its own
   `tgcalls`/WebRTC build, ABI packaging, and device validation.

7. Keep Linux and Web outside the first support matrix. Linux needs its own
   native audio backend and packaging; browser WebRTC needs a separate browser
   adapter and does not directly load desktop native artifacts.

8. Implement one-to-one voice calls first. Video, group calls, screen sharing,
   and livestreaming are separate milestones.

9. Do not mark a platform supported based on compilation alone. A platform is
   supported only after a two-account real-device voice call completes,
   reconnects or fails cleanly, hangs up, and releases audio resources.

## Required implementation gates

- Pin the selected upstream commit and record its license and transitive
  licenses.
- Build and inspect native artifacts for every claimed ABI:
  Windows x64, Android `arm64-v8a`/`armeabi-v7a`/`x86_64`, iOS device and
  simulator, and macOS.
- Add symbol/load tests for the media artifact separately from TDLib JSON FFI.
- Add the native bridge and permission/audio-session lifecycle tests.
- Verify that TDLib `updateCall` and signaling updates reach the media engine
  and that media-engine events return to the Flutter domain model.
- Run two-account real-device voice calls for each supported mobile target;
  run the Windows/macOS equivalent only after their native audio path is
  available.
- Test denied permissions, Bluetooth/headset route changes, backgrounding,
  network transition, reconnect, remote hang-up, local hang-up, and process
  termination.

## Consequences

Positive:

- Prevents the existing TDLib signaling binary from being mistaken for a
  complete Calls implementation.
- Keeps Flutter independent from a specific native engine until compatibility
  is proven.
- Makes platform/ABI and licensing gaps explicit before dependency changes.
- Allows a Windows x64 end-to-end slice to ship without pretending that its
  native binary supports Android, iOS, or macOS.
- Preserves one Flutter/domain contract while allowing each platform to use
  its own native audio, permission, lifecycle, and ABI implementation.

Costs:

- Calls cannot be declared complete yet.
- The first implementation is Windows x64 only; other platforms remain
  unsupported until their native artifacts and bridges exist.
- The complete cross-platform implementation needs native build work on each
  target rather than only Dart UI work.
- `tgcalls` adoption may require more of Telegram's native dependency graph
  than a single library file.

## Rejected alternatives

- Reusing `record`, `camera`, or `audioplayers` as the call engine: these do not
  implement Telegram Calls transport or signaling.
- Assuming `phoneConnectionWebrtc` in TDLib means WebRTC is embedded: it is
  call connection metadata/signaling, not a local media stack.
- Declaring Windows support from the presence of an old UWP project in
  `libtgvoip`: no current artifact or Flutter ABI has been built and tested.
- Adding a generic WebRTC package before proving how Telegram signaling,
  encryption, and media callbacks map to it.

## Verification record

This ADR is based on the repository audit performed on 2026-12-10 and the
upstream repository/build metadata linked above. No source, binary, dependency,
or architecture was added while making this decision.
