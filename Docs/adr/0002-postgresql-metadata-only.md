# ADR 0002: PostgreSQL for non-content metadata

## Status

Accepted for implementation. Production deployment is not configured.

## Decision

Use PostgreSQL with SQLAlchemy, Psycopg 3, and Alembic for identity and device metadata, subscription and quota ledgers, invoices and payment metadata, and audit records. Transaction services use synchronous sessions to keep row locks and unit-of-work boundaries explicit; FastAPI can run synchronous endpoints in its thread pool.

Never store messages, audio, transcripts, prompts, context, or translations in this database.

## Rationale

Atomic device replacement, quota reservation and settlement, package queues, transaction-hash uniqueness, and idempotent payment activation require strong transaction and constraint support. SQLite may be used for limited local experiments but is not evidence of production concurrency behavior.
