# ADR 0001 — Backend modular monolith

## Status

Accepted for foundation.

## Decision

Mulai dengan satu deployable Python backend yang memiliki modul internal tegas,
bukan microservices. Core, AI, identity, subscription, payment, dan admin hanya
dipisahkan ketika implementasinya hadir.

## Rationale

Phase 1 belum memiliki bukti kebutuhan operasional untuk service terpisah,
message broker, Redis, atau Kafka. Modular monolith menjaga transaction boundary
untuk device replacement, quota settlement, dan payment activation sambil tetap
memungkinkan ekstraksi bila beban aktual membuktikan kebutuhan.

## Constraints

- Core tidak bergantung pada Telegram atau provider AI konkret.
- Konten AI tidak disimpan permanen.
- TDLib hanya berjalan pada client.
