# ADR 0003: Content exists only during an active request

## Status

Accepted.

## Decision

User content exists only in in-memory request objects during the active request lifecycle. A bounded internal retry may reuse the same object before a terminal state. Success, terminal failure, timeout, or cancellation clears content references; a manual retry creates a new request.

## Consequences

- Persistent queues must not contain user content.
- Logs, traces, metrics, exception details, and crash reports must not contain user content.
- Reconciliation stores request IDs, status, and usage metadata, not payloads.
- Failure-path tests must verify that content sinks are not called.
