# Codex Handoff Checkpoint

Tanggal: 2026-12-03 (Asia/Jakarta)

Checkpoint ini mencatat implementasi development dan bukti verifikasi yang ada.
Owner mengizinkan push setelah pemeriksaan lokal; status CI membedakan hasil
commit lama dari perubahan yang belum diuji di remote.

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
- Flutter SDK `.tools` tetap lokal dan diabaikan Git; `git ls-files` tidak
  memuat SDK tersebut.
- TDLib Windows resmi pada commit pin telah dibangun dengan MSVC x64. CMake
  menerima `SANOVABASE_TDLIB_DIR`, memvalidasi PE x64, export JSON C API,
  dependency OpenSSL/zlib, dan `LoadLibrary`, lalu menyalin runtime ke bundle
  executable Flutter Windows. `sanovabase_client.exe` terbukti memuat
  `tdjson.dll`, OpenSSL, dan zlib dari direktori output.
- Workflow Android memvalidasi ABI, ELF machine, dependency, export JSON C API,
  dan payload APK. Workflow Apple memakai macOS/Xcode untuk membangun TDLib
  resmi dan XCFramework lalu memvalidasi slice serta linking.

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

Windows native TDLib serta bundle Flutter debug telah dibangun dan diuji lokal;
loader menemukan `tdjson.dll` dan export yang diperlukan. Run Windows terbaru di
GitHub, [47118272086](https://github.com/SanjiDewe/TG-Translator/actions/runs/47118272086),
gagal setelah kompilasi TDLib karena workflow pada SHA `db06341` menyalin nama
tetap `zlib1.dll`, sementara runner menyediakan `libz.dll`. Perbaikan nama DLL
ada pada commit lokal `a315cee`/`6ff8c2b`, belum diuji oleh run tersebut.

Run checkpoint `5972377` memberi Flutter Android build PASS; build native TDLib
Android gagal saat runner shutdown. Windows TDLib + Flutter CI kini PASS dan
artifacts tersedia. Apple masih menjalankan build resmi TDLib/framework slices;
belum ada hasil terminal atau artifact. Ketiadaan perangkat Apple fisik bukan
blocker bagi build macOS/Xcode.

## 4. Blocker aktual

- Windows `tdjson.dll`, dependency, dan pemuatan oleh executable Flutter
  terverifikasi lokal. Windows CI run
  [47140846699](https://github.com/SanjiDewe/TG-Translator/actions/runs/47140846699)
  pada checkpoint terbaru juga PASS untuk build/staging TDLib, Flutter debug
  bundle, dan upload artifacts.
- Run Android TDLib
  [47140846707](https://github.com/SanjiDewe/TG-Translator/actions/runs/47140846707)
  berakhir gagal: runner mengirim shutdown signal saat ARM64 berada pada
  `[611/612]`; proses keluar `143`, job ABI sekunder dan packaging dilewati, dan
  artifact Android `.so` tidak tersedia. Log tidak membuktikan apakah pemicunya
  penghentian manual atau layanan runner.
- Flutter Android build
  [47140846622](https://github.com/SanjiDewe/TG-Translator/actions/runs/47140846622)
  lulus. Apple
  [47140846631](https://github.com/SanjiDewe/TG-Translator/actions/runs/47140846631)
  masih aktif pada langkah build official TDLib/framework slices. Job belum
  mencapai packaging/validation/upload.
- Adapter payment production belum boleh diaktifkan tanpa keputusan/config Owner:
  pasangan network/asset aktif, wallet penerima, token contract, price source,
  RPC/indexer/provider, fee, dan finality. Core tetap provider-neutral.
- OIDC dan Admin Bot memerlukan registration, token/secret, webhook HTTPS, dan
  validasi live production. Generic adapter dan contract tests sudah ada.
- PostgreSQL 17 service aktif dan concurrency integration test sudah berhasil.
- Scan pola credential lokal pada seluruh tracked text files tidak menemukan
  kecocokan. Tidak ada binary native/build atau credential file yang tracked;
  `.env.example` hanya template konfigurasi. GitHub Secret Scan tetap menjadi
  pemeriksaan tambahan atas commit baru setelah push.
- Ketiadaan perangkat Android/iOS/macOS dan belum adanya device E2E bukan blocker
  implementasi development; itu gate integrasi/release terpisah.

## 5. Test yang sudah dijalankan

- `flutter analyze --no-pub` — PASS, `No issues found` setelah perubahan terbaru.
- Windows TDLib official build — PASS pada commit pin, MSVC x64; export symbol,
  dependency runtime, dan `LoadLibrary` tervalidasi.
- `flutter build windows --debug --no-pub` — PASS pada checkpoint lokal; output
  bundle berisi executable, `tdjson.dll`, OpenSSL, dan zlib. Validator native
  serta Dart FFI smoke check berhasil memuat DLL dari direktori output.
- Workflow Windows run `47118272086` — FAIL pada commit lama `db06341` saat
  staging zlib (`libz.dll` tersedia, `zlib1.dll` yang diharapkan tidak ada).
  Workflow lokal sekarang mengenali kedua nama dan mempertahankan nama asli.
- Android ABI validator, APK payload validator, Apple XCFramework packager,
  YAML, dan shell workflow telah melalui pemeriksaan lokal. CI checkpoint
  terbaru: Secret Scan, Flutter quality, Flutter Android, dan Windows TDLib +
  Flutter PASS; Android TDLib FAIL karena runner shutdown; Apple masih membangun.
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

Ambil hasil terminal Apple run `5972377`. Investigasi penghentian runner Android
dari metadata/log Actions; jangan mengubah build atau mengulang TDLib besar
sebelum penyebab shutdown dapat dibedakan dari kegagalan kompilasi. Payment
production tetap menunggu konfigurasi Owner yang diperlukan.

## 8. Perintah melanjutkan

```powershell
Set-Location 'F:\Telegram Core'
git status --short --branch
git log -3 --oneline
git show --stat --oneline HEAD
# Periksa CI untuk SHA terbaru sebelum mengulang build native yang mahal.
gh run list --branch main --limit 10
```

Owner telah mengizinkan push checkpoint setelah verifikasi lokal. Jangan push
perubahan lanjutan yang belum diverifikasi.
