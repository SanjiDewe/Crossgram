# Sanovabase Telegram AI Communication

Sanovabase adalah aplikasi Flutter lintas platform dengan backend Python 3.14.
Phase 1 berfokus pada Telegram private chat, TDLib lokal, text translation, dan
Voice-to-Text Translation tanpa penyimpanan permanen konten AI.

Sumber kebutuhan implementasi adalah
[`Docs/SANOVABASE_CANONICAL_SPEC.md`](Docs/SANOVABASE_CANONICAL_SPEC.md).

## Status

Foundation backend/client sedang dibangun dengan automated unit/contract tests.
Native TDLib, live external providers, PostgreSQL concurrency, dan package build
empat platform belum dinyatakan siap produksi. Lihat roadmap di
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
Telegram session atau auth key. Native build memerlukan toolchain platform yang
tercantum di `Docs/STATUS_2026-11-29.md`.
