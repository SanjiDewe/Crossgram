# TDLib Android CI Build Lock

Updated: 13 December 2026

The Android TDLib artifact is built only from Telegram's official
`tdlib/td` repository on an Ubuntu GitHub-hosted runner. No third-party TDLib
binary is accepted by the workflow.

## Pinned inputs

- TDLib repository: `https://github.com/tdlib/td.git`
- TDLib commit: `d18edaa2992e9caf2968d44b5fb8bec52ebd1e66`
- TDLib interface: current JSON C API (`td_create_client_id`, `td_send`,
  `td_receive`, `td_execute`)
- Flutter: `3.50.1`
- Android NDK: `28.2.13676358`
- Android CMake: `3.22.1`
- Minimum Android API used for TDLib: `23`
- Android ABIs: `arm64-v8a`, `armeabi-v7a`, `x86_64`
- OpenSSL: `openssl-3.5.10`
- Android STL: `c++_static`
- Runner: `ubuntu-24.04`
- Native CMake parallelism: `2` compile jobs per runner. This trades some compile
  speed for lower peak memory on standard hosted runners.
- Host source-generation build type: `Release`; Android output remains explicitly
  controlled by the official script's `RelWithDebInfo` setting.
- Native build command timeout: `110` minutes, with a `130` minute job timeout.
  The separate buffer allows validation and artifact upload to run after an
  internal timeout instead of losing evidence to a runner-level cancellation.

## Required CI validation

1. Checkout must resolve to the exact TDLib commit above.
2. Build OpenSSL through the upstream `example/android` script. Generate TDLib
   cross-compilation sources through the official `prepare_cross_compiling`
   CMake target, then build the official Android `tdjson` target with the same
   pinned toolchain inputs. The wrapper must not enable
   `TD_GENERATE_SOURCE_FILES` for the host configure: upstream makes that
   option add the generation target to `ALL`, which causes an unnecessary full
   host TDLib build. The upstream environment checker remains unchanged.
3. Every ABI must contain a non-empty `libtdjson.so`.
4. Every library must export the four current JSON C API symbols.
5. Flutter contract tests for request correlation must pass.
6. The Flutter APK must build with the libraries under Android `jniLibs`.
7. The final APK must contain `lib/<abi>/libtdjson.so` for every pinned ABI.
8. Install and boot an Android x86_64 emulator, then load the packaged library
   through Flutter FFI. The hosted Ubuntu runner must have access to `/dev/kvm`.
9. Preserve the universal Flutter APK before the emulator smoke test; the
   smoke test must not replace the artifact used for ARM64 validation.
10. Build and validate a separate Android instrumentation app/test APK pair.
    The final app and test APKs must identify the same application package and
    use `AndroidJUnitRunner`.

The generated libraries, OpenSSL build, source checkout, and APK build outputs
remain CI artifacts. They are not committed to the Sanovabase repository.

## CI execution model

The native pipeline is deliberately split so a failed compiler invocation does
not consume all ABI and Flutter build time before producing evidence:

1. OpenSSL is built once by the official upstream script, validated, cached, and
   uploaded as the shared input for native jobs.
2. Compiler outputs use a pinned-input ccache key per ABI. A cache hit can skip
   repeated compilation after an interrupted attempt; it does not replace the
   official source or native validation.
3. `arm64-v8a` is the fail-fast production gate. A failure prevents the secondary
   ABI jobs from starting.
4. After the gate passes, `armeabi-v7a` and `x86_64` build in parallel with
   independent caches, logs, timeouts, and artifacts.
5. Flutter tests, APK packaging, and APK-content validation run only after all
   native libraries pass symbol validation.
6. Expensive build commands use `continue-on-error` only long enough to preserve
   logs and partial evidence. A dedicated following step then returns the actual
   failure status.
7. Native jobs record periodic CPU, memory, disk, process, and ccache evidence
   beside the build log so future slow-build investigations do not depend on a
   runner log that may be unavailable after cancellation.
8. The emulator cache stores the emulator package, Android `platform-tools`, and
   the API 36 Google APIs x86_64 system image. A pinned temporary Android user/AVD
   home keeps creation and emulator lookup consistent across the job.
9. Android Gradle repositories use Google's hosted Maven Central mirror to avoid
   observed HTTP 429 rate limits from `repo.maven.apache.org`. The APK build
   makes up to two delayed retries after its first attempt when an HTTP 429 is
   present in the build log.

The workflow is triggered by changes to Android packaging, the TDLib FFI bridge,
or the locked Flutter dependency files. Changes to this workflow itself also
trigger it; documentation-only changes do not. Manual `workflow_dispatch` can
run it independently of path filters.

## Latest verified result

Run [49118199168](https://github.com/SanjiDewe/Crossgram/actions/runs/49118199168)
for commit `79cd1819d3a75d7ebdf76c5c14feb02e049ecb18` passed OpenSSL, all three
ABI builds, universal APK preservation, APK native-library validation,
emulator setup, Flutter FFI smoke, and separate instrumentation APK validation.
The resulting artifact was then executed by Firebase Test Lab matrix
`matrix-3sx5f1wmkyvcp` on physical Pixel 8a/API 34; its one native-loader test
passed. This does not imply real-account Telegram E2E or release readiness.
