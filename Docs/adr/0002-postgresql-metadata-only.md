# ADR 0002 — PostgreSQL untuk metadata non-konten

## Status

Accepted for implementation; deployment belum dikonfigurasi.

## Decision

Gunakan PostgreSQL melalui SQLAlchemy, Psycopg 3, dan Alembic untuk identity/device,
subscription/quota ledger, invoice/payment, dan audit metadata. Service transaksi
menggunakan session sinkron agar row-lock dan unit-of-work tetap eksplisit; FastAPI
dapat menjalankan endpoint sinkron tersebut di threadpool. Jangan gunakan
database ini untuk message, audio, transcription, prompt/context, atau translation.

## Rationale

Atomic device replacement, quota reservation/settlement, package queue, tx-hash
uniqueness, dan idempotent payment activation membutuhkan transaction dan
constraint yang kuat. SQLite dapat dipakai untuk eksperimen lokal terbatas tetapi
tidak menjadi bukti concurrency produksi.
