# Sanovabase Flutter client

Flutter client untuk Telegram AI Communication. Target platform produk adalah
Android, iOS, Windows, dan macOS; keberadaan scaffold platform bukan bukti bahwa
build native sudah siap.

Boundary Dart yang sudah tersedia mencakup autentikasi Telegram OIDC/PKCE,
Device Key dan DPoP, secure storage, subscription overview, translation,
Voice Translation orchestration, state chat lokal, serta Unlink/Revoke yang
membedakan revocation backend dari penghapusan TDLib lokal.

Entrypoint default tetap menampilkan state jujur "Telegram belum terhubung"
sampai adapter browser/deep-link dan TDLib native dikomposisikan. Jangan mengganti
state tersebut dengan data contoh seolah integrasi produksi sudah aktif.

Verifikasi Dart yang didukung pada host saat ini:

```powershell
..\..\.tools\flutter\bin\flutter.bat analyze --no-pub
..\..\.tools\flutter\bin\flutter.bat test
..\..\.tools\flutter\bin\dart.bat format --output=none --set-exit-if-changed lib test
```

Blocker native dan hasil verifikasi aktual dicatat di
`../../Docs/STATUS_2026-11-29.md`.
