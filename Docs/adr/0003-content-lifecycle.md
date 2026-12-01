# ADR 0003 — Konten hanya hidup dalam request aktif

## Status

Accepted.

## Decision

Konten user hanya berada pada object request in-memory selama lifecycle aktif.
Retry internal terbatas boleh memakai object yang sama sebelum terminal state.
Success, terminal failure, timeout, atau cancellation menghapus referensi konten;
manual retry membuat request baru.

## Consequences

- Queue persisten tidak boleh berisi konten.
- Log, trace, metrics, exception detail, dan crash report tidak boleh memuat konten.
- Reconciliation menyimpan request ID, status, dan usage metadata, bukan payload.
- Test failure paths wajib memeriksa bahwa content sink tidak dipanggil.
