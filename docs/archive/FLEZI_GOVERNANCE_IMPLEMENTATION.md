# Flezi — Agent Governance & Observability Platform: Implementation Plan (v1)

Companion to [`FLEZI_GOVERNANCE_REQUIREMENTS.md`](./FLEZI_GOVERNANCE_REQUIREMENTS.md). Requirement
IDs (A1–A8, B1/B2/B6/B8, C1–C3, D1–D2) refer to that document. **Governance & Compliance (B3, B4,
B5, B7) is owned by a separate team** and is out of scope for this plan.

## Architecture

The **LLM gateway is the interception hub.** All agent traffic enters through it; a **normalization
layer** converts each inbound API dialect (Anthropic / OpenAI / Gemini) into one internal
`AgentEvent` / span record. That record feeds two paths:

1. **Persistence** — observability store (sessions, spans, trajectory). *(The immutable audit trail
   is consumed downstream by the separate Governance team.)*
2. **Inline security** — guardrails and the incident kill-switch, evaluated before the request is
   forwarded to the provider.

The sandbox becomes an **optional downstream execution target**, not the entry point.

```
agent (Claude Code / Cursor / Copilot / Gemini CLI)
        │  base URL → Flezi
        ▼
┌──────────────────────────────────────────────┐
│  LLM Gateway  (backend/routers/llmgw.py)       │
│   ├─ inbound adapters (anthropic/openai/gemini)│  ← WS1
│   ├─ normalize → AgentEvent / span             │  ← WS2
│   ├─ inline security (guardrails / kill-switch) │  ← WS4
│   └─ forward to provider (LiteLLM)             │
└───────────────┬───────────────────────────────┘
                ├─► persistence: AgentEvent            ← WS2  (→ Governance team's audit)
                └─► observability APIs + dashboard          ← WS3
optional: agent runs inside sandbox (OpenSandbox) with egress policy   ← WS6
```

### Reuse baseline (verified paths)

| Concern | Reuse | Path |
|---|---|---|
| Proxy entry | `proxy_messages` | `backend/routers/llmgw.py:583`, `backend/services/llmgw_service.py` |
| Capture | `ChatMessage`, `TokenUsage` | `backend/models/chat_message.py`, `backend/models/token_usage.py` |
| Guardrails | `GuardrailPolicy` + service | `backend/models/guardrail.py`, `backend/services/guardrails.py` |
| Identity / budget | `VirtualKey` (`token_limit`) | `backend/models/virtual_key.py` |
| Teams / egress | `Group.network_policy` | `backend/models/group.py` |
| Provider config | `LLMConfig` (`model_map`) | `backend/models/llm_config.py` |
| Live view | events WS, pool/metrics, poller | `backend/routers/events.py`, `backend/routers/pool.py`, `backend/services/state_poller.py` |
| Reporting | `render_usage_report` | `backend/services/usage_report.py` |
| Isolation | OpenSandbox client + spawn | `backend/services/opensandbox_client.py`, `backend/routers/spawn.py` |
| Admin UI | api-keys, config, groups, guardrails, usage, users | `frontend/app/admin/*` |

## Workstreams

### WS1 — Multi-format inbound gateway (C1, C2)
- Add `POST /api/llmgw/v1/chat/completions` (OpenAI dialect) and a Gemini endpoint alongside the
  existing `/v1/messages`. Refactor `llmgw_service.py` so request/response translation is per-dialect
  but converges on one normalized internal shape.
- **New:** `backend/services/adapters/anthropic.py`, `openai.py`, `gemini.py`.
- **Modify:** `backend/routers/llmgw.py`, `backend/services/llmgw_service.py`.
- **Verify:** a Claude Code request, a Cursor/OpenAI request, and a Gemini request each produce an
  identical normalized event and route to the correct provider via `LLMConfig.model_map`.

### WS2 — Unified agent-activity schema + registry (A1, A2, A5)
- Introduce an `AgentEvent` / span record carrying `agent_id`, `session_id`, `run_id`, `team_id`,
  `model`, tokens, tool-call summary, span timing, and status. Extends/​supersedes `ChatMessage`.
- Add an **agent/session registry** grouping requests into agents → sessions → runs → spans.
- **New:** `backend/models/agent_event.py`, registry service, DB migration.
- **Modify:** capture path in `backend/services/llmgw_service.py`.
- **Verify:** a multi-turn Claude Code session groups into one session with ordered spans and a
  reconstructed tool trajectory (A4).

### WS3 — Observability APIs + fleet dashboard (A3, A4, A7, A8)
- Endpoints: fleet list, session detail (replay), spans/trajectory, per-agent/team analytics. Reuse
  the events WebSocket + `pool/metrics` for the live view and `usage_report` for analytics.
- **New:** `backend/routers/observability.py`, `frontend/app/admin/agents/*` (fleet + session replay).
- **Verify:** dashboard shows live agents; opening a session replays prompts/responses + tool timeline.

### WS4 — Security controls (B1, B2, B6)
- Extend guardrails with prompt-injection defense + PII **redaction** mode. Add JIT/short-lived keys
  and an **incident kill-switch** (suspend agent / revoke key / freeze team), enforced inline in the
  proxy before forwarding.
- **Modify:** `backend/services/guardrails.py`, `backend/models/virtual_key.py`,
  `backend/routers/llmgw.py`.
- **New:** admin incident action endpoint + UI control.
- **Verify:** a blocked/redacted prompt is enforced; killing a key immediately rejects its next request.

### WS6 — Agent-only sandbox mode (D1, D2)
- Repurpose spawn/OpenSandbox to launch **agents** (not developer IDEs); apply `Group.network_policy`
  egress per sandbox. Sunset developer-facing IDE surfaces from the product path.
- **Modify:** `backend/routers/spawn.py`, `backend/services/opensandbox_client.py`, related
  `frontend` views.
- **Verify:** an agent runs in a sandbox with default-deny egress; no browser-IDE entry point remains.

> **Handed to the Governance team (out of scope):** immutable audit trail (was WS5, B5), policy-as-code
> (B3), approval gates / bounded autonomy (B4), and the compliance traceability matrix (was WS7, B7).
> This plan exposes the normalized `AgentEvent` stream (WS2) as the hand-off they consume.

## Sequencing

WS1 → WS2 → WS3 form the observability spine, running roughly in parallel with WS4 (security controls);
WS6 (sandbox) proceeds alongside.

- **Phase 1 (v1):** WS1–WS4, WS6 core.
- **Phase 2:** FinOps ($ cost / circuit breakers / chargeback); advanced signals (A6);
  threat intelligence (B8).
- **Phase 3:** Evaluation & QA + Continuous Improvement.

## Testing strategy

Extend `api-test/*` with:
- **Per-dialect gateway tests** (Anthropic / OpenAI / Gemini) asserting identical normalized events.
- **Multi-turn session test** asserting trajectory reconstruction.
- **Security test** asserting block / redact / kill-switch enforcement.

## Verification (whole effort)

- **Coverage** — every box in the reference diagrams maps to a requirement ID (see the appendix in
  the requirements doc); deferred items marked Phase 2/3.
- **Grounding** — every "reuse" path above exists in the repo.
- **Consistency** — the four scope decisions appear across scope, functional requirements, phasing,
  and risks (esp. the gateway-only limitation in A4 + Risks).
