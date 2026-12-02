# Codex Handoff Checkpoint

Tanggal: 2026-12-02 (Asia/Jakarta)

Checkpoint ini mencatat implementation development lokal terbaru. Tidak ada
push; checkpoint hanya boleh diamankan dengan commit lokal.

## 1. Pekerjaan selesai dan bukti

- Backend, migration PostgreSQL, provider-neutral AI boundary, payment state
  machine, entitlement `paid_waiting_capacity`, maintenance/promotion, dan Admin
  Bot core tersedia.
- Concrete `TdJsonTelegramClient` menangani TDLib authorization, event receiver,
  private-chat loading, identity, sender, dan safe-send reconciliation.
- Entrypoint default mengomposisikan runtime nyata dari konfigurasi `dart-define`:
  secure TDLib encryption key, application-support directories, TDLib client,
  authorization UI, browser/deep-link, recorder, backend transport, dan app UI.
- Chat UI menghubungkan plain send, outgoing preview/edit/direct send, incoming
  manual/auto translation, cancellation, Voice Translation text-only send,
  per-chat settings, backend OIDC login, subscription, dan payment history.
- Preferences global/per-chat dipersistensikan melalui secure storage dengan
  validasi envelope dan write read-back verification.
- Runtime tetap mempublikasikan akun/chat TDLib ketika backend metadata gagal,
  aman saat connection `ready` mendahului account hydration, dan menemukan
  private chat baru dari live message.
- Provider tidak di-hardcode ke Alibaba pada core/client composition. Adapter
  Alibaba tetap dipilih melalui konfigurasi backend.
- Flutter SDK `.tools` tetap lokal dan ignored. Tidak ada push.

## 2. File berubah

Periksa commit lokal terbaru dengan `git show --stat --oneline HEAD`. Kelompok
perubahan checkpoint ini:

- `apps/client/lib/src/app/` — runtime configuration/bootstrap/host/composition.
- `apps/client/lib/src/features/auth/` — TDLib authorization dan backend-login
  lifecycle.
- `apps/client/lib/src/features/chat/` — composed chat, runtime hydration,
  discovery, send/translation/voice/cancel wiring.
- `apps/client/lib/src/features/translation/` — secure preferences persistence
  dan per-chat isolation fix.
- `apps/client/lib/src/telegram/infrastructure/` — TDLib encryption key manager.
- `apps/client/test/` — test configuration/bootstrap/auth/key/preferences/runtime/UI.
- `apps/client/pubspec.yaml` dan lock — direct `path_provider` dependency.
- Dokumentasi audit, roadmap, README client, dan handoff ini.

## 3. Pekerjaan sedang berlangsung / status terakhir

Implementation client yang dapat diselesaikan tanpa native binary sudah
terhubung dan targeted tests terakhir PASS. Dokumentasi lama yang menyebut
browser/deep-link/TDLib/recorder belum di-wire telah diperbarui.

## 4. Blocker aktual

- Library official TDLib belum tersedia pada package Flutter sebagai
  `tdjson.dll`, `libtdjson.so`, atau artefak Darwin/iOS. Akibatnya runtime native
  nyata belum dapat dimuat dan diuji end-to-end dari executable.
- Adapter payment production belum boleh diaktifkan tanpa keputusan/config Owner:
  pasangan network/asset aktif, wallet penerima, token contract, price source,
  RPC/indexer/provider, fee, dan finality. Core tetap provider-neutral.
- OIDC dan Admin Bot memerlukan registration, token/secret, webhook HTTPS, dan
  validasi live production. Generic adapter dan contract tests sudah ada.
- PostgreSQL 17 terpasang, tetapi service `postgresql-x64-17` berstatus `Stopped`
  dan tidak ada listener port 5432. Dua integration test database tidak dapat
  masuk setup sampai service dijalankan. Codex tidak mengubah service sistem.
- Traceback pertama sebelum sanitasi sempat menampilkan credential database dari
  environment lokal. Jangan salin nilainya ke repo/log; rotasi credential lokal
  tersebut sebelum dipakai kembali.
- Ketiadaan perangkat Android/iOS/macOS dan belum adanya device E2E bukan blocker
  implementasi development; itu gate integrasi/release terpisah.

## 5. Test yang sudah dijalankan

- `flutter analyze --no-pub` — PASS, `No issues found` setelah perubahan terbaru.
- Full Flutter suite terbaru — 149 PASS, termasuk hydration failure, payment
  metadata, new-chat discovery, per-chat isolation, persistence, dan cancellation.
- Backend `pytest -q` — 190 PASS, 2 SKIPPED.
- Ketika `SANOVABASE_RUN_POSTGRES_TESTS=1` diaktifkan, 2 ERROR pada setup karena
  PostgreSQL lokal tidak dapat dihubungi. Harness kini fail dalam sekitar 5 detik
  dengan error tersanitasi dan tidak mencetak parameter koneksi.
- Ruff untuk test PostgreSQL — PASS. Mypy — PASS, 48 source files.

## 6. Test belum dijalankan / belum terbukti

- Native TDLib load/login/live update/send/reconciliation dengan library resmi.
- Dua PostgreSQL concurrency integration tests setelah service lokal aktif.
- Live Telegram OIDC, chain/payment provider, dan Admin Bot webhook/delivery.
- Device/package E2E Android, Windows, iOS, dan macOS.

## 7. Langkah berikutnya paling penting

Jalankan secret/artifact scan, lalu buat commit lokal. Sesudah checkpoint aman,
lanjutkan gap development non-external yang masih dapat dibuktikan tanpa
native/device E2E.

## 8. Perintah melanjutkan

```powershell
Set-Location 'F:\Telegram Core'
git status --short --branch
git log -3 --oneline
& '.\.tools\flutter\bin\flutter.bat' --version
Push-Location 'apps/client'
& '..\..\.tools\flutter\bin\flutter.bat' analyze --no-pub
& '..\..\.tools\flutter\bin\flutter.bat' test --no-pub
Pop-Location
```

Jangan push tanpa instruksi Owner.
