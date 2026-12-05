# ADR 0001: Modular monolith backend

## Status

Accepted for the project foundation.

## Decision

Start with one deployable Python backend with clearly separated internal modules, not microservices. Separate core, AI, identity, subscription, payment, and administration only as their implementations are introduced.

## Rationale

Phase 1 has no operational evidence that separate services, a message broker, Redis, or Kafka are needed. A modular monolith preserves transaction boundaries for device replacement, quota settlement, and payment activation while leaving room for extraction if measured load justifies it.

## Constraints

- Core code must not depend on Telegram or a concrete AI provider.
- AI content must not be stored persistently.
- TDLib runs only in the client.
