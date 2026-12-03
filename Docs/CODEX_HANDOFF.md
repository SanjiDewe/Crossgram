# Codex Handoff Checkpoint

Tanggal: 2026-12-03 (Asia/Jakarta)

Checkpoint ini mencatat implementation development lokal terbaru. Checkpoint
terakhir diamankan dengan commit lokal; push dilakukan hanya setelah verifikasi
Owner.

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
  per-chat settings, backend OIDC login, subscription, payment history, dan
  pembuatan invoice dari pilihan backend yang terverifikasi.
- Backend menyediakan katalog plan/route payment terautentikasi dan fail-closed;
  Flutter menampilkan expected amount, fee, jumlah transfer final, alamat,
  token/asset identifier, dan countdown 30 menit dari invoice authoritative.
- Tombol support/refund membuka kanal Telegram dan email yang disetujui Owner.
- Admin Bot menambah `/help`, `/users`, `/user`, `/invoice`, dan `/audit` untuk
  metadata operasional berbatas. Command tidak menampilkan konten user atau
  secret provider dan tetap Owner-only/private-chat.
- Admin Bot kini memiliki workflow support case metadata-only: `/cases`, `/case`,
  `/case_new`, `/case_status`, `/case_note`, `/case_action`, dan
  `/case_outcome`, dengan status, catatan, tindakan, serta hasil tersimpan dan
  diaudit tanpa menyimpan isi chat/audio/transkripsi.
- TDLib message lifecycle kini mempertahankan identitas final dari
  `updateMessageSendSucceeded`, status sending/sent/failed/read dari update
  Telegram, edit/delete update, dan proyeksi history synchronized.
- Concrete TDLib adapter kini menyediakan reply, edit, delete, forward, dan
  bounded text-history loading; UI menyediakan message actions serta status
  pesan yang bersumber dari TDLib.
- Preferences global/per-chat dipersistensikan melalui secure storage dengan
  validasi envelope dan write read-back verification.
- Runtime tetap mempublikasikan akun/chat TDLib ketika backend metadata gagal,
  aman saat connection `ready` mendahului account hydration, dan menemukan
  private chat baru dari live message.
- Provider tidak di-hardcode ke Alibaba pada core/client composition. Adapter
  Alibaba tetap dipilih melalui konfigurasi backend.
- Flutter SDK `.tools` tetap lokal dan ignored. Tidak ada push.
- TDLib Windows resmi pada commit pin telah dibangun dengan MSVC x64. CMake
  menerima `SANOVABASE_TDLIB_DIR`, memvalidasi PE x64, export JSON C API,
  dependency OpenSSL/zlib, dan `LoadLibrary`, lalu menyalin runtime ke bundle
  executable Flutter Windows. `sanovabase_client.exe` terbukti memuat
  `tdjson.dll`, OpenSSL, dan zlib dari direktori output.

## 2. File berubah

Kelompok perubahan checkpoint 2026-12-03 ini:

- `src/sanovabase/payment/contracts.py`, `src/sanovabase/api/auth_runtime.py`, dan
  `src/sanovabase/api/payment_routes.py` — provider-neutral route catalog dan
  endpoint payment options.
- `src/sanovabase/api/admin_bot_routes.py` — metadata user/invoice/audit Owner.
- `apps/client/lib/src/features/payment/` — backend options API dan purchase UI.
- `apps/client/lib/src/app/`, `features/chat/`, dan
  `features/translation/presentation/` — wiring purchase serta support.
- `tests/test_payment_api.py`, `tests/test_admin_bot_api.py`, dan test Flutter
  terkait payment/support/composition.
- `src/sanovabase/db/models.py` dan
  `migrations/versions/20261203_0009_support_cases.py` — persistence support
  case metadata.
- `tests/test_admin_bot_api.py` — test workflow support case dan audit.
- Audit development, roadmap, dan handoff ini.
- `apps/client/windows/CMakeLists.txt`, `apps/client/windows/runner/CMakeLists.txt`,
  dan `apps/client/windows/cmake/validate_tdjson_windows.ps1` — validasi dan
  packaging runtime TDLib Windows berbasis `SANOVABASE_TDLIB_DIR`.

## 3. Pekerjaan sedang berlangsung / status terakhir

Implementation internal yang dapat diselesaikan tanpa menebak konfigurasi
production sudah terhubung. Katalog route payment tetap kosong/fail-closed sampai
provider production diberikan. Windows native TDLib packaging sudah selesai;
Android native artifact masih menunggu workflow Ubuntu resmi.

## 4. Blocker aktual

- Android `libtdjson.so` dan artefak Darwin/iOS belum tersedia. Windows
  `tdjson.dll` sudah tersedia, dipaketkan, dan dimuat oleh executable Windows.
- Android artifact masih memerlukan eksekusi GitHub Actions Ubuntu; sesi lokal
  ini tidak memiliki operasi dispatch workflow.
- Adapter payment production belum boleh diaktifkan tanpa keputusan/config Owner:
  pasangan network/asset aktif, wallet penerima, token contract, price source,
  RPC/indexer/provider, fee, dan finality. Core tetap provider-neutral.
- OIDC dan Admin Bot memerlukan registration, token/secret, webhook HTTPS, dan
  validasi live production. Generic adapter dan contract tests sudah ada.
- PostgreSQL 17 service aktif dan concurrency integration test sudah berhasil.
- Secret scan tracked files tidak menemukan credential nyata. Credential runtime
  tetap hanya berasal dari environment lokal dan tidak boleh disalin ke repo/log.
- Ketiadaan perangkat Android/iOS/macOS dan belum adanya device E2E bukan blocker
  implementasi development; itu gate integrasi/release terpisah.

## 5. Test yang sudah dijalankan

- `flutter analyze --no-pub` — PASS, `No issues found` setelah perubahan terbaru.
- Windows TDLib official build — PASS pada commit pin, MSVC x64; export symbol,
  dependency runtime, dan `LoadLibrary` tervalidasi.
- `flutter build windows --release` dengan `SANOVABASE_TDLIB_DIR` — PASS; bundle
  memuat `sanovabase_client.exe`, `tdjson.dll`, OpenSSL, dan zlib.
- Process smoke check executable Windows — PASS; proses hidup dan modul
  `tdjson.dll`, `libssl-3-x64.dll`, `libcrypto-3-x64.dll`, dan `zlib1.dll`
  terlihat pada module list proses.
- Full Flutter suite terbaru — 154 PASS, termasuk purchase flow, support,
  hydration failure, payment metadata, new-chat discovery, persistence, dan
  cancellation.
- Targeted Flutter TDLib/runtime/UI verification setelah message/history batch —
  32 PASS; `flutter analyze --no-pub` PASS.
- Backend `pytest -q` — 197 PASS, 2 SKIPPED.
- `SANOVABASE_RUN_POSTGRES_TESTS=1 uv run pytest -q
  tests/test_postgresql_concurrency.py` — 2 PASS setelah service PostgreSQL 17
  aktif.
- Ruff pada file backend yang diubah — PASS. Mypy — PASS, 46 source files.
- `uv run pytest -q tests/test_admin_bot_api.py` — 17 PASS, termasuk workflow
  support case metadata-only dan audit perubahan.

## 6. Test belum dijalankan / belum terbukti

- Native TDLib Android load/login/live update/send/reconciliation dengan library
  resmi. Windows loader/module validation sudah terbukti; Telegram login dan
  live send/receive belum dijalankan.
- Live Telegram OIDC, chain/payment provider, dan Admin Bot webhook/delivery.
- Device/package E2E Android, Windows, iOS, dan macOS.

## 7. Langkah berikutnya paling penting

Jalankan workflow Android TDLib pada Ubuntu GitHub Actions dan sediakan artefak
`.so` untuk validasi/package Android. Payment production tetap menunggu
config Owner yang diperlukan.

## 8. Perintah melanjutkan

```powershell
Set-Location 'F:\Telegram Core'
git status --short --branch
git log -3 --oneline
git show --stat --oneline HEAD
uv run pytest -q
Push-Location 'apps/client'; & '..\..\.tools\flutter\bin\flutter.bat' analyze --no-pub; Pop-Location
```

Jangan push tanpa instruksi Owner.
