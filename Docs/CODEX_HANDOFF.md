# Codex Handoff Checkpoint

Tanggal: 2026-12-04 (Asia/Jakarta)

Checkpoint ini mencatat implementasi development dan bukti verifikasi yang ada.
Status CI selalu merujuk ke SHA yang dicantumkan; hasil CI dari SHA sebelumnya
tidak membuktikan perubahan lokal setelah SHA tersebut.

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
- Flutter integration smoke test kini menginisialisasi `FfiTdJsonNativePort` dan
  memanggil `td_create_client_id`, sehingga seluruh symbol dicari oleh Dart FFI
  dan loader benar-benar membuka library platform. Apple workflow juga memakai
  native process-loader check dan kini menambahkan Dart FFI smoke terhadap
  framework macOS yang dipaketkan; langkah baru tersebut belum dijalankan di
  macOS CI.

## 2. File berubah

Perubahan implementasi terdahulu dan checkpoint lokal 2026-12-04:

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
- `README.md` — status project diselaraskan dengan bukti implementasi terbaru.
- `apps/client/windows/CMakeLists.txt`, `apps/client/windows/runner/CMakeLists.txt`,
  dan `apps/client/windows/cmake/validate_tdjson_windows.ps1` — validasi dan
  packaging runtime TDLib Windows berbasis `SANOVABASE_TDLIB_DIR`.
- `apps/client/integration_test/tdlib_native_loader_test.dart`, `pubspec.yaml`,
  dan `pubspec.lock` — smoke test native melalui Flutter FFI.
- `apps/client/tool/tdlib_native_loader_smoke.dart` dan
  `.github/workflows/flutter-apple.yml` — validasi simbol serta pemanggilan
  `td_create_client_id` melalui Dart FFI terhadap framework macOS hasil bundle.
- `.github/workflows/flutter-windows.yml`, `flutter-apple.yml`, dan
  `tdlib-android.yml` — menjalankan Flutter FFI smoke test Windows, iOS
  Simulator, dan Android emulator setelah artifact lolos validasi. macOS
  menggunakan native `dlopen`/`dlsym` smoke check yang sudah ada.

## 3. Pekerjaan sedang berlangsung / status terakhir

Remote `origin/main` berada pada `83742c0` saat pemeriksaan sebelum push. Empat
commit lokal setelah SHA itu mencakup Flutter FFI smoke, concurrency PostgreSQL,
dan Dart FFI macOS smoke. Worktree telah diverifikasi bersih sebelum dokumentasi
status ini diperbarui. Perubahan FFI belum memiliki hasil CI pada SHA lokal.
Flutter FFI native-loader smoke test lulus lokal pada Windows terhadap TDLib
resmi di `F:\Dev\tdlib-windows-x64`. Ketiadaan perangkat Apple fisik bukan
blocker bagi build macOS/Xcode atau simulator CI.

## 4. Blocker aktual

- Windows `tdjson.dll`, dependency, dan pemuatan oleh executable Flutter
  terverifikasi lokal. Windows CI run
  [47140846699](https://github.com/SanjiDewe/TG-Translator/actions/runs/47140846699)
  pada checkpoint terbaru juga PASS untuk build/staging TDLib, Flutter debug
  bundle, dan upload artifacts.
- Smoke test Flutter FFI baru lulus di Windows lokal. Windows CI terakhir pada
  SHA `5972377` belum memuat commit smoke test terbaru; verifikasi CI menunggu
  run untuk SHA setelah push.
- Run Android TDLib
  [47140846707](https://github.com/SanjiDewe/TG-Translator/actions/runs/47140846707)
  pada SHA `5972377` berakhir gagal. Log menunjukkan ccache dipakai tetapi
  restore miss; tidak ada cache compiler sebelumnya. Link `td/libtdjson_private.a` mulai pada
  `15:54:42.733Z`; runner menerima shutdown pada `16:00:38.510Z` (setidaknya
  5m55s berada pada operasi itu), lalu exit `143`. Tidak ada diagnostic compiler;
  log tidak menentukan apakah service runner dihentikan atau run dibatalkan
  manual. ABI sekunder dan packaging dilewati. Daftar artifact run hanya memuat
  OpenSSL 19.3 MB; tidak ada `.so`, resource log, atau cache TDLib yang tersimpan.
- Flutter Android build
  [47140846622](https://github.com/SanjiDewe/TG-Translator/actions/runs/47140846622)
  lulus pada SHA `5972377`. Apple
  [47140846631](https://github.com/SanjiDewe/TG-Translator/actions/runs/47140846631)
  dilaporkan `in_progress` pada SHA `5972377`; pembaruan terakhir API GitHub
  `2026-12-03T15:42:52Z`. Job terakhir terlihat di langkah build official
  TDLib/framework slices, belum mencapai packaging/validation/upload. Log job
  tidak berhasil diambil pada pemeriksaan ini.
- Perubahan lokal menambahkan test Flutter FFI di Windows, iOS Simulator, dan
  Android emulator. Android emulator test baru dapat berjalan setelah
  seluruh ABI selesai dibangun dan APK lulus pemeriksaan.
- Adapter payment production belum boleh diaktifkan tanpa keputusan/config Owner:
  pasangan network/asset aktif, wallet penerima, token contract, price source,
  RPC/indexer/provider, fee, dan finality. Core tetap provider-neutral.
- OIDC dan Admin Bot memerlukan registration, token/secret, webhook HTTPS, dan
  validasi live production. Generic adapter dan contract tests sudah ada.
- PostgreSQL 17 aktif. Kelima test integration concurrency lulus, termasuk
  promosi paid entitlement, webhook pembayaran identik, dan expiry invoice saat
  dua worker berjalan bersamaan.
- Scan pola credential lokal pada seluruh tracked text files tidak menemukan
  kecocokan pada diff commit lokal. Tidak ada binary native/build atau
  credential file yang tracked; `.env.example` hanya template konfigurasi.
  GitHub Secret Scan terakhir lulus pada SHA `83742c0`; scan untuk commit yang
  dipublikasikan berikutnya tetap harus diperiksa.
- Ketiadaan perangkat Android/iOS/macOS dan belum adanya device E2E bukan blocker
  implementasi development; itu gate integrasi/release terpisah.

## 5. Test yang sudah dijalankan

- `flutter analyze integration_test/tdlib_native_loader_test.dart` — PASS setelah
  penambahan test FFI ini. Full `flutter analyze --no-pub` lulus pada checkpoint
  sebelumnya.
- `flutter pub get --offline` — PASS; dependency `integration_test` berasal dari
  Flutter SDK dan tidak mengunduh paket baru dari jaringan.
- `flutter test --no-pub -d windows integration_test/tdlib_native_loader_test.dart`
  — PASS dua kali terhadap `tdjson.dll` dan dependency lokal; test memanggil
  `td_create_client_id` melalui Dart FFI.
- `flutter analyze integration_test/tdlib_native_loader_test.dart` — PASS.
- `flutter analyze --no-pub tool/tdlib_native_loader_smoke.dart` — PASS.
- `dart run tool/tdlib_native_loader_smoke.dart
  F:\Dev\tdlib-windows-x64\tdjson.dll` — PASS lokal pada Windows; FFI menemukan
  symbol dan `td_create_client_id` menghasilkan ID positif. Ini belum
  membuktikan eksekusi smoke baru terhadap framework macOS.
- Secret-pattern scan terhadap diff lokal — tidak menemukan kecocokan. Daftar
  tracked files tidak memuat output build, binary native, SDK `.tools`, atau
  file credential.
- YAML workflow Windows, Apple, dan Android — parse PASS dengan PyYAML.
- Android run log `47140846707` — compile tidak melaporkan error; proses aktif
  pada link `libtdjson_private.a` selama sekurangnya 5m55s sebelum runner shutdown
  dengan exit `143`. Ccache restore miss dan tidak ada artifact/cache native
  hasil job.
- Windows TDLib official build — PASS pada commit pin, MSVC x64; export symbol,
  dependency runtime, dan `LoadLibrary` tervalidasi.
- `flutter build windows --debug --no-pub` — PASS pada checkpoint lokal; output
  bundle berisi executable, `tdjson.dll`, OpenSSL, dan zlib. Validator native
  serta Dart FFI smoke check berhasil memuat DLL dari direktori output.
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
  tests/test_postgresql_concurrency.py` — 5 PASS setelah service PostgreSQL 17
  aktif. Cakupan meliputi unique device, quota row-lock, promosi entitlement
  tepat sekali, webhook payment identik tepat sekali, dan claim expiry invoice
  tepat sekali oleh worker yang bersaing.
- `uv run --offline ruff check tests/test_postgresql_concurrency.py` — PASS.
- Ruff pada file backend yang diubah — PASS. Mypy — PASS, 46 source files.
- `uv run pytest -q tests/test_admin_bot_api.py` — 17 PASS, termasuk workflow
  support case metadata-only dan audit perubahan.

## 6. Test belum dijalankan / belum terbukti

- Flutter FFI smoke test Android emulator, iOS simulator, dan macOS melalui
  workflow lokal ini belum dijalankan di CI. Android library resmi belum
  tersedia karena runner dihentikan; Apple build masih berlangsung.
- Dart FFI macOS bundle smoke step baru belum berjalan; Apple run yang masih
  aktif memakai SHA lama `5972377` dan tidak memuat perubahan lokal ini.
- Native TDLib Android login/live update/send/reconciliation dengan library
  resmi. Windows loader/module validation sudah terbukti; Telegram login dan
  live send/receive belum dijalankan.
- Live Telegram OIDC, chain/payment provider, dan Admin Bot webhook/delivery.
- Device/package E2E Android, Windows, iOS, dan macOS.

## 7. Langkah berikutnya paling penting

Lanjutkan polling Apple run
[47140846631](https://github.com/SanjiDewe/TG-Translator/actions/runs/47140846631),
yang masih berstatus `in_progress` pada SHA lama, lalu periksa run baru untuk
commit setelah dipublikasikan. Pastikan Flutter FFI tests dan Secret Scan lulus
pada SHA baru; periksa hasil Android/Apple native dan artifact sebelum
menyatakan platform selesai. Android runner shutdown tetap tidak memiliki bukti
penyebab yang lebih spesifik daripada exit `143`.

## 8. Perintah melanjutkan

```powershell
Set-Location 'F:\Telegram Core'
git status --short --branch
git log -3 --oneline
git show --stat --oneline HEAD
# Periksa CI untuk SHA terbaru sebelum mengulang build native yang mahal.
gh run list --branch main --limit 10
```

Jangan rerun build native yang lama/mahal sebelum memeriksa status, log, dan
artifact run untuk SHA yang sama.
