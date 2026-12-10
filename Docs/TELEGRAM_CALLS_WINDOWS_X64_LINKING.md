# Windows x64 tgcalls-WebRTC Linking Audit

Date: 2026-12-11  
Branch: `codex/telegram-native-features`  
tgcalls: `690e8150f36ce6d7144cc11aa12217a31f1f3e5d`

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
| Windows SDK/CRT | Windows SDK `10.0.26100.0`, MSVC `14.44.35207` | Microsoft runtime terms | local toolchain inspected |

The rnnoise and zlib sources were used from temporary audit directories and
were not silently copied into the repository. Their provenance must be made a
first-class build input before a distributable DLL is produced.

## Compile configuration

The successful source compilation used:

```text
MSVC Hostx64\x64 14.44.35207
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
- the link still fails with exactly 12 MSVC STL symbols, including:
  `__std_rotate`, `__std_adjacent_find_4`,
  `__std_min_element_4i`, `__std_min_element_8u`,
  `__std_max_element_4i`, `__std_max_element_8i`,
  `__std_min_element_f_`, `__std_max_element_f_`, and
  `__std_minmax_element_f_`.

The symbols are referenced by members inside the supplied `webrtc.lib`. The
installed MSVC library directory has `msvcprt.lib`, `msvcrt.lib`, and CRT
libraries, but no matching `msvcp140.lib`/newer STL import library providing
these symbols. The installed IDE `msvcp140.dll` was also inspected and did not
export the required names. Adding arbitrary import definitions would be an ABI
fabrication and is explicitly not acceptable.

The failed link did create an import-library intermediate, but no DLL was
produced. That intermediate is not a deliverable and must not be packaged.

## Blocker classification

This is a binary/toolchain compatibility blocker between the pinned WebRTC
archive and the installed MSVC runtime/toolset. It is not evidence that the
tgcalls protocol or the C bridge is incompatible.

Valid resolution options:

1. Obtain the exact MSVC/v145 STL runtime import libraries and matching runtime
   DLLs used to build the WebRTC archive, then verify their ABI and license
   before packaging them; or
2. Rebuild the pinned WebRTC source/package with the installed MSVC toolset and
   `/MD`, preserving the same WebRTC revision and Windows x64 configuration;
   or
3. Install the matching Visual Studio/v145 toolset and rerun this manifest.

Option 2 is a WebRTC rebuild, not a tgcalls or TDLib change. It requires owner
approval if it changes the currently pinned WebRTC binary provenance. Until
one of these options is selected and evidenced, this task must not proceed to
DLL packaging or Flutter FFI loading.

## Deliverable status

- Native DLL: **not produced**; link is blocked by the 12 runtime symbols.
- Export verification: **not applicable**; no valid DLL exists.
- DLL load test: **not run**; no valid DLL exists.
- Native smoke test: **not run**; it would require a valid DLL.
- Flutter FFI integration: **intentionally not added**; loading a missing or
  ABI-invalid DLL would make the existing Windows build misleading/broken.
- TDLib signaling implementation: unchanged and preserved.
- Other platforms: unchanged; no porting started.
