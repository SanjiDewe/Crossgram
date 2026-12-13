# Windows x64 tgcalls-WebRTC Linking Audit

Date: 2026-12-11  
Branch: `codex/telegram-native-features`  
tgcalls: `690e8150f36ce6d7144cc11aa12217a31f1f3e5d`

> Status update (2026-12-11): the historical MSVC 14.44 link failure below is
> superseded. With MSVC v145/14.52 and the same verified WebRTC archive, the
> 54-object link succeeds and produces
> `F:\TelegramCoreDeps\calls-build-msvc145\tg_calls_native.dll`. The relink
> required the Windows SDK Media Foundation libraries (`mf.lib`, `mfplat.lib`,
> `mfuuid.lib`, and `mfcore.lib`) because the archive contains Media Foundation
> codec objects. The original failure text is retained as audit history, not as
> the current status.

## Scope

This is the link-stage follow-up to
[`TELEGRAM_CALLS_WINDOWS_X64_READINESS.md`](TELEGRAM_CALLS_WINDOWS_X64_READINESS.md).
No tgcalls commit, TDLib artifact, public bridge contract, or WebRTC lock was
changed.

## Actual Windows source set

The source baseline was taken from Unigram's
[`Telegram.Native.Calls.vcxproj`](https://raw.githubusercontent.com/TelegramMessenger/Unigram/develop/Telegram.Native.Calls/Telegram.Native.Calls.vcxproj),
then resolved against the pinned local tgcalls checkout. It produced 53 local
tgcalls `.cpp` sources plus `telegram_calls_bridge.cpp` (54 objects total).

The source groups are:

- core tgcalls: `ChannelManager`, `FieldTrialsConfig`, `AudioDeviceHelper`,
  `CodecSelectHelper`, `CryptoHelper`, `EncryptedConnection`, `Instance`,
  `LogSinkImpl`, `Message`, `StaticThreads`, `ThreadLocalObject`;
- V2 signaling/networking: all listed `tgcalls/v2/*.cpp` implementation files;
- group support required by the pinned V2 implementations;
- `third-party/json11.cpp`, `utils/gzip.cpp`;
- Windows desktop/UWP capture support selected by Unigram;
- the Sanovabase C ABI bridge.

Tests, macOS sources, Android sources, CLI sources, and wasm sources were not
included in the Windows DLL link.

## Dependency manifest

| Dependency | Provenance/version | License | Build result |
|---|---|---|---|
| tgcalls | pinned git commit above | LGPL-3.0 | 53 translation units compiled |
| WebRTC | `UnigramDev/webrtc-uwp`, `webrtc-2026-11-25-1`, `REVISION=6408c6fa21a8333a8a79d995db830a8d3cec4e41` | BSD-3-Clause | x64 static archive verified; link blocker below |
| rnnoise | Unigram commit `d796d166b093a0675b46468d2ebecef1b965f0dd`, `Telegram.Native.Calls/rnnoise` | BSD-style notices retained in upstream headers | 7 C sources compiled into `rnnoise.lib` |
| zlib | official `madler/zlib` tag `v1.3.1`, commit `51b7f2abdade71cd9bb0e7a373ef2610ec6f9daf` | zlib | `zlib.lib` compiled with MSVC x64 |
| Windows SDK/CRT | Windows SDK `10.0.28000.0`, MSVC `14.52.37025` | Microsoft runtime terms | v145 x64 build verified |

The rnnoise and zlib sources were used from temporary audit directories and
were not silently copied into the repository. Their provenance must be made a
first-class build input before a distributable DLL is produced.

## Compile configuration

The successful source compilation used:

```text
MSVC Hostx64\x64 14.52.37025
/std:c++20 /EHsc /W3 /bigobj /MP /MD /DNDEBUG
/DWEBRTC_WIN /DTGCALLS_UWP_DESKTOP /DWIN32_LEAN_AND_MEAN /DNOMINMAX
/D_USE_MATH_DEFINES /DM_PI=3.14159265358979323846
```

Include roots were WebRTC headers, WebRTC BoringSSL headers, the tgcalls root
and `tgcalls` directory, rnnoise include/src, zlib source root, and the local
bridge directory.

`/MD` is required: the first link attempt proved that the WebRTC archive uses
`MD_DynamicRelease`; compiling tgcalls with the default static CRT produced
`LNK2038 RuntimeLibrary` errors. `/DNDEBUG` is also required for this release
archive: otherwise the WebRTC headers request debug-only
`SequenceCheckerImpl::ExpectationToString` and the two-argument
`UnreachableCodeReached` symbol that the archive does not provide.

## Link evidence

With the corrected `/MD` and `/DNDEBUG` configuration:

- 54/54 objects compile;
- rnnoise and zlib symbols resolve;
- tgcalls/WebRTC API symbols resolve;
- no TDLib or bridge ABI symbols remain unresolved;
- the v145 link resolves the WebRTC STL, Media Foundation, tgcalls, rnnoise,
  and zlib symbols;
- the final DLL is generated and contains the bridge exports listed below.

The former STL symbol issue was caused by using MSVC 14.44 against the archive
produced with v145. It is not reproduced with the installed v145 toolchain.

The failed link did create an import-library intermediate, but no DLL was
produced. That intermediate is not a deliverable and must not be packaged.

## Historical blocker classification

The former linker blocker was the missing v145/MSVC STL environment. Visual
Studio 2026 v145 is now installed and selected explicitly; the pinned WebRTC
archive links successfully with tgcalls using `/MD` and x64.

The Flutter Release AOT issue was resolved by the local provenance-preserving
4.0.1 Windows plugin fork documented in the F-build report. The remaining
blocker is functional: no real two-account Telegram voice call has yet been
run.

## Deliverable status

- Native DLL: **produced** at `F:\TelegramCoreDeps\calls-build-msvc145\tg_calls_native.dll`.
- Export verification: **passed**; all ten `tg_calls_*` C ABI exports are present.
- DLL load test: **passed** from the packaged Debug bundle.
- Native smoke test: **passed**; all ten exports resolve, engine init and
  shutdown pass, invalid handles are rejected, create/destroy completes, and
  the process exits with code `0`.
- Flutter FFI integration: **added** in `telegram_calls_ffi.dart` and bundled
  through the Windows CMake/runner targets.
- TDLib signaling implementation: unchanged and preserved.
- Other platforms: unchanged; no porting started.
