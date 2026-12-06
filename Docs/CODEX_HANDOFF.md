# CI and Development Handoff

Updated: 6 December 2026 (Asia/Jakarta)

This handoff records evidence retrieved from `origin/main` and the current local workspace review on 6 December 2026. A workflow result applies only to the commit shown in its run. A skipped workflow is not evidence for a code path it did not build. Local changes may be uncommitted; check `git status` before treating them as part of `origin/main`.

## Repository state

- Repository: `SanjiDewe/TG-Translator`, branch `main`.
- The last committed local checkout was `6ece432`; the working tree now contains uncommitted login-source and voice-admission changes plus test and documentation updates. See the local workspace state before assuming synchronization with `origin/main`.
- `.tools/flutter` is local and ignored by Git.
- CI paths are scoped by workflow. Documentation-only changes are excluded from Secret Scan; manual `workflow_dispatch` remains available.

## Latest verified CI

- Secret Scan: [run 47607887748](https://github.com/SanjiDewe/TG-Translator/actions/runs/47607887748), commit `6ece432` — **passed**.
- Apple TDLib and Flutter integration: [run 47607887817](https://github.com/SanjiDewe/TG-Translator/actions/runs/47607887817), commit `6ece432` — **in progress** at the latest check on 6 December 2026; no final conclusion is available.
- Local backend verification for the uncommitted login-source and voice-admission changes: targeted tests **31 passed**; full backend suite **218 passed, 7 PostgreSQL integration tests skipped**; Ruff and `git diff --check` passed. These results apply only to the local workspace, not a pushed commit. The skipped PostgreSQL tests require `SANOVABASE_RUN_POSTGRES_TESTS=1` and a test database.

- Android TDLib and Flutter integration: [run 47539198077](https://github.com/SanjiDewe/TG-Translator/actions/runs/47539198077), commit `c32b6b2` — **passed**. All three Android ABI libraries passed validation, the APK included the libraries, and the Android emulator FFI smoke test passed. The run took 11m11s, including the initial fill of the expanded emulator SDK cache.
- Flutter Android build: [run 47539197335](https://github.com/SanjiDewe/TG-Translator/actions/runs/47539197335), commit `c32b6b2` — **passed** in 4m53s.
- Secret Scan: [run 47539197324](https://github.com/SanjiDewe/TG-Translator/actions/runs/47539197324), commit `c32b6b2` — **passed** in 9s.
- Apple TDLib and Flutter integration: older run [47524569507](https://github.com/SanjiDewe/TG-Translator/actions/runs/47524569507), commit `4c123ca`, ended cancelled after reaching its five-hour job timeout while the simulator FFI smoke step was active. The updated workflow at `6ece432` separates native compilation from Flutter verification and bounds the simulator smoke step; its current result remains pending as noted above.
- Backend, Flutter quality, Flutter Android, and Windows workflows last passed on commit `42ea40d` on 3 December 2026. The 5 December changes were CI and documentation changes; those workflows were not triggered by the relevant path filters.

## Resolved Android CI failures

The Android workflow reached the runner after the repository became public. Subsequent logs exposed and resolved the following issues:

1. The emulator setup installed an Android image but did not install or expose `adb`.
2. `adb` was added to the setup step's current `PATH`; adding it only through `GITHUB_PATH` was insufficient for commands in that same step.
3. The runner's Java setup changed `HOME`, so the workflow now sets explicit `ANDROID_USER_HOME` and `ANDROID_AVD_HOME` directories.
4. The Ubuntu runner had `/dev/kvm` but the runner user lacked permission. The workflow grants access before launching the x86_64 emulator and fails with a clear message if KVM is absent.

The complete run at `b4a511a` passed after those fixes. The later Android APK build was blocked by repeated HTTP 429 responses from Maven Central. The Android Gradle repositories now use Google's Maven Central mirror, and the APK step retries a limited number of times when HTTP 429 is reported. Run `47539198077` passed with this configuration. It also populated the expanded emulator SDK cache with the emulator binary, `platform-tools`, and the system image; a later run is needed to measure warm-cache savings.

## Workflow behavior

- Backend, Flutter quality, platform builds, and native TDLib builds use `push`/`pull_request` path filters for their source, configuration, dependency, and workflow files.
- Secret Scan runs on non-documentation pushes and pull requests. Markdown, documentation directories, license, and notice-only changes are ignored.
- Workflow-only changes run the workflow when its own path is listed. Manual dispatch can run it regardless of changed paths.
- Native Android, Apple, and Windows builds cache their pinned dependency/build inputs. A first cache fill is expected to take longer than a warm run.
- Android Gradle resolves Maven Central artifacts through Google's hosted mirror to avoid the observed rate limiting from `repo.maven.apache.org`. The APK build retries up to two times after its first attempt only when the log reports HTTP 429.

## Current implementation and production gates

Backend foundations, the Flutter runtime composition, and the concrete TDLib JSON C API adapter are present. Android packaging and Android emulator FFI are verified by the run above. Windows TDLib packaging and loading have prior CI evidence. The checked Apple run has no final result.

The project is not production-ready. Live Telegram OIDC and Admin Bot configuration, payment/wallet/chain integrations, public backend deployment, signing/distribution, and platform release validation remain open. Physical-device E2E is separate from hosted CI and has not been demonstrated here.

## Continue work

```powershell
Set-Location 'F:\Telegram Core'
git status --short --branch
git log -5 --oneline
```

Before rerunning an expensive workflow, check its latest run, job steps, logs, and artifacts for the same commit. Start with [the current implementation audit](DEVELOPMENT_IMPLEMENTATION_AUDIT_2026-12-05.md), [the Android build lock](TDLIB_ANDROID_BUILD_LOCK.md), and [the roadmap](SANOVABASE_IMPLEMENTATION_ROADMAP.md).
