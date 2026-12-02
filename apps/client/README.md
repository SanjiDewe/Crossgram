# Sanovabase Flutter client

Flutter client untuk Telegram AI Communication. Target platform produk adalah
Android, iOS, Windows, dan macOS; keberadaan scaffold platform bukan bukti bahwa
build native sudah siap.

Boundary Dart yang sudah tersedia mencakup autentikasi Telegram OIDC/PKCE,
Device Key dan DPoP, secure storage, subscription overview, translation,
Voice Translation orchestration, state chat lokal, serta Unlink/Revoke yang
membedakan revocation backend dari penghapusan TDLib lokal.

Entrypoint default sekarang memvalidasi konfigurasi `dart-define`, memuat atau
membuat kunci enkripsi TDLib dari secure storage, membuat direktori TDLib lokal,
dan mengomposisikan adapter TDLib, browser/deep-link, recorder, backend, serta UI
runtime. Jika library TDLib resmi belum dipaketkan atau konfigurasi wajib belum
ada, aplikasi berhenti pada error aman; aplikasi tidak menampilkan data contoh.

Konfigurasi runtime wajib diberikan tanpa hardcode provider:

- `SANOVABASE_TELEGRAM_API_ID`
- `SANOVABASE_TELEGRAM_API_HASH`
- `SANOVABASE_BACKEND_URL` (HTTPS untuk production; HTTP hanya loopback saat development)
- `SANOVABASE_REDIRECT_URL` bila callback bukan `sanovabase://auth/callback`

Verifikasi Dart yang didukung pada host saat ini:

```powershell
..\..\.tools\flutter\bin\flutter.bat analyze --no-pub
..\..\.tools\flutter\bin\flutter.bat test
..\..\.tools\flutter\bin\dart.bat format --output=none --set-exit-if-changed lib test
```

Blocker native dan hasil verifikasi aktual dicatat di
`../../Docs/STATUS_2026-11-29.md`.
