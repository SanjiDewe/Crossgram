# TDLib Android CI Build Lock

Updated: 2 December 2026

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
- Native CMake parallelism: `2` compile jobs per runner. This intentionally
  trades some compile speed for lower peak memory on standard private-repository
  runners.
- Host source-generation build type: `Release`; Android output remains explicitly
  controlled by the official script's `RelWithDebInfo` setting.

## Required CI validation

1. Checkout must resolve to the exact TDLib commit above.
2. Build OpenSSL through the upstream `example/android` script. Generate TDLib
   cross-compilation sources through the official `prepare_cross_compiling`
   CMake target, then build the official Android `tdjson` target with the same
   pinned toolchain inputs. The upstream environment checker remains unchanged.
3. Every ABI must contain a non-empty `libtdjson.so`.
4. Every library must export the four current JSON C API symbols.
5. Flutter contract tests for request correlation must pass.
6. The Flutter APK must build with the libraries under Android `jniLibs`.
7. The final APK must contain `lib/<abi>/libtdjson.so` for every pinned ABI.

The generated libraries, OpenSSL build, source checkout, and APK build outputs
remain CI artifacts. They are not committed to the Sanovabase repository.

## CI execution model

The native pipeline is deliberately split so a failed compiler invocation does
not consume all ABI and Flutter build time before producing evidence:

1. OpenSSL is built once by the official upstream script, validated, cached, and
   uploaded as the shared input for native jobs.
2. `arm64-v8a` is the fail-fast production gate. A failure prevents the secondary
   ABI jobs from starting.
3. After the gate passes, `armeabi-v7a` and `x86_64` build in parallel with
   independent caches, logs, timeouts, and artifacts.
4. Flutter tests, APK packaging, and APK-content validation run only after all
   native libraries pass symbol validation.
5. Expensive build commands use `continue-on-error` only long enough to preserve
   logs and partial evidence. A dedicated following step then returns the actual
   failure status.

The workflow is triggered by changes to Android packaging, the TDLib FFI bridge,
or the locked Flutter dependency files. Workflow and documentation-only changes
do not trigger the native build. Manual `workflow_dispatch` is required to test
workflow-only changes, preventing an expensive native build on every CI edit.
