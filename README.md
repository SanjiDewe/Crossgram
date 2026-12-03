# Sanovabase Telegram AI Communication

Sanovabase adalah aplikasi Flutter lintas platform dengan backend Python 3.14.
Phase 1 berfokus pada Telegram private chat, TDLib lokal, text translation, dan
Voice-to-Text Translation tanpa penyimpanan permanen konten AI.

Sumber kebutuhan implementasi adalah
[`Docs/SANOVABASE_CANONICAL_SPEC.md`](Docs/SANOVABASE_CANONICAL_SPEC.md).

## Status

Core backend, alur utama Flutter, dan adapter concrete TDLib telah
diimplementasikan dengan automated tests. TDLib Windows telah dipaketkan dan
dimuat secara lokal. Artefak native Android belum tersedia dari CI terakhir
(runner berhenti dengan exit 143); build Apple belum memiliki hasil final yang
terverifikasi. PostgreSQL concurrency integration tests lokal: 5 PASS.

Project belum production-ready: OIDC/Admin Bot live, provider pembayaran
produksi, deployment backend publik, dan verifikasi native Android/Apple masih
tersisa. Untuk bukti terbaru, commit, dan status CI, lihat
[`Docs/CODEX_HANDOFF.md`](Docs/CODEX_HANDOFF.md). Roadmap implementasi ada di
[`Docs/SANOVABASE_IMPLEMENTATION_ROADMAP.md`](Docs/SANOVABASE_IMPLEMENTATION_ROADMAP.md).

## Backend development

Persyaratan:

- Python 3.14
- `uv`

```powershell
uv sync --all-groups
uv run pytest
uv run uvicorn sanovabase.api.app:app --reload
```

Salin `.env.example` menjadi `.env` untuk development dan isi hanya konfigurasi
yang diperlukan. Jangan commit secret.

Authentication routes tetap fail-closed (`503`) sampai database, Telegram OIDC
credentials, redirect allowlist, dan Ed25519 signing key dikonfigurasi. Translation
route juga tetap `503` sampai endpoint, API key, dan model Alibaba Singapore
dikonfigurasi.

## Client development

Client Flutter berada di `apps/client`. Gunakan SDK lokal repository:

```powershell
cd apps/client
& ..\..\.tools\flutter\bin\flutter.bat --no-version-check pub get
& ..\..\.tools\flutter\bin\flutter.bat --no-version-check analyze
& ..\..\.tools\flutter\bin\flutter.bat --no-version-check test
```

TDLib session dan database tetap lokal pada perangkat; backend tidak menerima
Telegram session atau auth key. Persyaratan native build dan status toolchain
terverifikasi dicatat di [`Docs/CODEX_HANDOFF.md`](Docs/CODEX_HANDOFF.md).
