# CI and Development Handoff

Updated: 9 December 2026 (Asia/Jakarta)

## Current checkpoint — 9 December 2026

The current branch and `origin/main` were at `e2ef5b7` before this local change set. GitHub Actions for that commit completed Flutter quality, Windows, Android, and secret scan successfully; Apple integration reported failure because its native build job was cancelled and its dependent Flutter job skipped. The cancelled job has no actionable logs. An earlier Apple run on `cb87abf` completed its builds and macOS FFI smoke test, but its iOS Simulator FFI test hit the 15-minute timeout. This change raises that smoke-test limit to 30 minutes and the Apple Flutter job limit to 90 minutes. The current uncommitted client changes have no hosted CI results yet.

Most recent CI evidence available in this workspace (runs validate their stated commit only):

- Flutter quality: [run 48122573007](https://github.com/SanjiDewe/TG-Translator/actions/runs/48122573007), `e2ef5b7` — **success**.
- Flutter Windows build: [run 48122572790](https://github.com/SanjiDewe/TG-Translator/actions/runs/48122572790), `e2ef5b7` — **success**.
- Android build: [run 48122572908](https://github.com/SanjiDewe/TG-Translator/actions/runs/48122572908), `e2ef5b7` — **success**.
- The earlier Android build on `cb87abf` failed ([run 48100923748](https://github.com/SanjiDewe/TG-Translator/actions/runs/48100923748)); the successful `e562427` run above is the later result.
- Official TDLib Android integration: [run 48103938869](https://github.com/SanjiDewe/TG-Translator/actions/runs/48103938869), `e562427` — **success** (latest run on that workflow; not triggered by `e2ef5b7`).
- Secret scan: [run 48122572921](https://github.com/SanjiDewe/TG-Translator/actions/runs/48122572921), `e2ef5b7` — **success**.
- Flutter Apple integration: [run 48122572846](https://github.com/SanjiDewe/TG-Translator/actions/runs/48122572846), `e2ef5b7` — **failure**; native job was cancelled and the dependent Flutter job skipped, with no retained diagnostic logs. The preceding Apple run on `cb87abf` ([run 48100923831](https://github.com/SanjiDewe/TG-Translator/actions/runs/48100923831)) failed when its iOS Simulator FFI smoke test exceeded 15 minutes; iOS/macOS builds and macOS FFI smoke completed. The current change gives the simulator test 30 minutes.
- Backend/PostgreSQL: [run 47724121404](https://github.com/SanjiDewe/TG-Translator/actions/runs/47724121404), `771c75f` — **success**; backend source has not changed since that validation according to the current change set.

Commit `522dd92` reached GitHub and its secret scan passed, but its Flutter quality job failed because CI returned exit code 1 for three informational `prefer_null_aware_operators` findings in `sanovabase_app.dart`; that commit’s local analyzer had shown the findings without a nonzero exit. The callback expressions are now null-aware and local `flutter analyze --no-pub` reports no issues. The 231-test suite and format check passed before that three-line lint correction. The current correction commit still needs hosted CI. The latest source also fixes the TDLib background-download shutdown regression; the full suite passed after that fix. `git diff --check` was clean apart from Git's LF/CRLF notices. No artifact or credential was intentionally added; the secret scan and clean-tree check are recorded after the latest push. See [the capability gap map](SANOVABASE_TELEGRAM_CAPABILITY_GAP_MAP.md) for implementation limits and [the roadmap](SANOVABASE_IMPLEMENTATION_ROADMAP.md) for product scope. The 6 December audit and 8 December CI block below are retained as dated history, not current status.

---

## Historical CI check — 8 December 2026

Remote `main` is at `771c75ffd1d251f8f7e439efa58fac112c0c753a` (`771c75f`). Latest visible workflow runs are successful, but they do not all validate the same commit:

- Flutter quality: [run 47724121529](https://github.com/SanjiDewe/TG-Translator/actions/runs/47724121529), `771c75f` — **success**.
- Flutter Windows build: [run 47724121434](https://github.com/SanjiDewe/TG-Translator/actions/runs/47724121434), `771c75f` — **success**.
- Backend and PostgreSQL: [run 47724121404](https://github.com/SanjiDewe/TG-Translator/actions/runs/47724121404), `771c75f` — **success**.
- Secret scan: [run 47724121386](https://github.com/SanjiDewe/TG-Translator/actions/runs/47724121386), `771c75f` — **success**.
- Official TDLib and Flutter Apple integration: [run 47680364558](https://github.com/SanjiDewe/TG-Translator/actions/runs/47680364558), `18be7a1` — **success**.
- Flutter Android build: [run 47680364550](https://github.com/SanjiDewe/TG-Translator/actions/runs/47680364550), `18be7a1` — **success**.
- Official TDLib Android and Flutter integration: [run 47663541042](https://github.com/SanjiDewe/TG-Translator/actions/runs/47663541042), `ad1fd84` — **success**.

The local checkpoint `a77fa9c` is not on GitHub, so it has no hosted CI result. The three platform workflows now include `apps/client/lib/**` in both `push` and `pull_request` path filters. This closes the previous gap where a Flutter-only chat or presentation edit could pass the quality workflow but skip Windows, Android, or Apple builds. The native TDLib Android workflow remains scoped to its native/FFI inputs because it builds official TDLib binaries and validates packaging, a separate slower integration gate.

Local validation: `flutter test --no-pub` passed 230 tests, `flutter analyze --no-pub` reported no issues, formatting passed across 134 Dart files, and `git diff --check` passed. The workflow-filter edits themselves have not been pushed or run on GitHub. Branch protection has no required status checks configured, according to the repository branch metadata; green Actions runs therefore are not enforced merge requirements.

The previous 6 December handoff snapshot is retained below as history; its run IDs and branch state are not current.

---

## Historical snapshot — 6 December 2026

Updated: 6 December 2026 (Asia/Jakarta)

This document records a live check of the GitHub Actions runs visible for the `main` branch on 6 December 2026 and local verification in this checkout. Each workflow result applies only to the commit shown in its run. A green run on an older commit does not certify the current commit.

## Repository state

- Repository: `SanjiDewe/TG-Translator`; branch: `main`.
- Remote and local HEAD at the time checked: `56652b1273130089ec89a15d8aee01b8d8afb490` (`56652b1`).
- GitHub reported that only Secret Scan ran on that exact push commit, because the other workflows use path filters.
- The local TDLib startup fix, its regression test, and this documentation refresh are included in the local commit created for this update. That commit is not pushed; `origin/main` remains at `56652b1` until the user chooses to push.
- `.tools/flutter` and the downloaded Windows TDLib artifact under `.tools/tdlib-windows-x64/` are local ignored files, not repository content.

## Latest GitHub Actions results for `main`

Checked through GitHub Actions on 6 December 2026. The latest visible run per workflow is successful; runs cover several commits:

- Backend and PostgreSQL: [run 47610881126](https://github.com/SanjiDewe/TG-Translator/actions/runs/47610881126), commit `ca93006` — **success**.
- Secret scan: [run 47614905250](https://github.com/SanjiDewe/TG-Translator/actions/runs/47614905250), commit `56652b1` — **success**. This is the only listed workflow run on the current remote `main` commit at the time of the check.
- Official TDLib and Flutter Apple integration: [run 47607887817](https://github.com/SanjiDewe/TG-Translator/actions/runs/47607887817), commit `6ece432` — **success**. This supersedes the earlier five-hour cancelled attempt [run 47524569507](https://github.com/SanjiDewe/TG-Translator/actions/runs/47524569507) on `4c123ca`.
- Flutter Android build: [run 47539197335](https://github.com/SanjiDewe/TG-Translator/actions/runs/47539197335), commit `c32b6b2` — **success**.
- Official TDLib Android and Flutter integration: [run 47539198077](https://github.com/SanjiDewe/TG-Translator/actions/runs/47539198077), commit `c32b6b2` — **success**.
- Flutter quality: [run 47174516732](https://github.com/SanjiDewe/TG-Translator/actions/runs/47174516732), commit `42ea40d` — **success**.
- Flutter Windows build: [run 47174516853](https://github.com/SanjiDewe/TG-Translator/actions/runs/47174516853), commit `42ea40d` — **success**.

Therefore, “all latest CI workflows on `main` are green” is accurate. “Every workflow ran on the latest `main` commit” is not accurate: path filters mean only Secret Scan ran on `56652b1`. Documentation-only edits are excluded from the CI workflows; manually dispatch a workflow when its paths were not changed but a fresh run is needed.

## Local verification of the current TDLib startup change

The local Windows startup fix requests the initial TDLib authorization state explicitly after starting the JSON event receiver. This addresses the observed screen remaining at “Menyiapkan TDLib…” when TDLib does not emit the initial state until asked. It also lowers TDLib log verbosity to avoid flooding the terminal.

Verified locally before the documentation update:

- `flutter test --no-pub test\td_json_telegram_client_test.dart` — **11 tests passed**.
- `flutter analyze --no-pub` — **No issues found**.
- `git diff --check` — **passed**.
- Full Flutter test suite and a Windows interactive Telegram login were **not run**. A Windows login requires the TDLib DLLs and valid Telegram API ID/hash supplied to that specific Flutter process.

This local change has no GitHub CI result until pushed. Documentation edits are excluded by path filters and will not trigger normal CI workflows.

## Windows local run

Follow the step-by-step setup in [`apps/client/README.md`](../apps/client/README.md#run-on-windows). In particular, `SANOVABASE_TDLIB_DIR` must point to the extracted directory that directly contains `tdjson.dll`, its OpenSSL DLLs, and exactly one zlib DLL. API ID and API hash must be passed again as `--dart-define` options whenever starting a new Flutter process; they are compile-time values and are not inherited from hosting environment variables.

## Readiness boundary

Green CI confirms only the jobs and checks described by those workflow runs. It does not establish completed Telegram OIDC or local TDLib account authorization, live message send/receive, production payment verification, physical-device E2E, rollback readiness, or release distribution. The app's `/health` endpoint returning HTTP 200 confirms backend process health only. See the [current development audit](DEVELOPMENT_IMPLEMENTATION_AUDIT_2026-12-06.md) for the remaining development, device E2E, and deployment work.

## Before starting more CI

```powershell
Set-Location 'F:\Telegram Core'
git status --short --branch
git log -5 --oneline
```

Check the workflow's changed-path filter, current run for the exact commit, jobs, logs, and artifacts before dispatching an expensive native build.
