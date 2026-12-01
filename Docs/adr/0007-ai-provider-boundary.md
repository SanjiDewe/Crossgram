# ADR 0007: Provider-neutral AI boundary and Alibaba Singapore adapter

- Status: Accepted foundation; live provider gates pending
- Date: 2026-11-29

## Context

Alibaba Cloud Model Studio Singapore is the approved initial provider, but the
translation/STT models, language matrix, pricing, retention, and live usage
evidence have not yet passed production gates. Product flows must not depend on
Alibaba request objects or SDK availability.

Current Alibaba documentation recommends workspace-specific Singapore endpoints
under `{WorkspaceId}.ap-southeast-1.maas.aliyuncs.com`; API keys, endpoints, and
model lists cannot be mixed between regions. Qwen-MT exposes an OpenAI-compatible
chat-completions contract with `translation_options` and token usage metadata.

Sources:

- <https://www.alibabacloud.com/help/en/model-studio/singapore-regional-access-information>
- <https://docs.modelstudio.console.alibabacloud.com/en/model-studio/qwen-mt-api>

## Decision

- Product/application code depends on `TranslationProvider` and
  `SpeechRecognitionProvider` protocols only.
- Use a small `httpx` Alibaba translation adapter instead of adding an OpenAI or
  DashScope SDK dependency before Python 3.14 compatibility is proven.
- Require an HTTPS workspace-specific Singapore compatible-mode endpoint. Reject
  legacy China, Virginia, trial, and wrong-protocol endpoints by default.
- Keep model names, endpoint, and API key in backend configuration.
- Product text quota is source-character based. Provider token counts are retained
  only as non-content usage evidence and are not substituted for product units.
- Commit quota reservation before the external call; do not hold a database row
  lock over provider network latency.
- Settle proven success/partial billable usage, release only explicit non-billable
  failures, and leave unknown outcomes reserved for reconciliation.
- Provider errors may contain status code, request ID, and usage disposition, but
  never source text, translated text, audio, transcript, or provider secret.
- Do not implement a concrete STT adapter until model, format, availability,
  endpoint, billing evidence, and retention are verified in Singapore.

## Consequences

- Changing provider/model does not change Flutter or product orchestration.
- Mock HTTP contract tests prove request/response mapping but do not prove live
  credentials, regional availability, language quality, pricing, or retention.
- Unknown external outcomes need an operational reconciliation worker before
  production traffic.
