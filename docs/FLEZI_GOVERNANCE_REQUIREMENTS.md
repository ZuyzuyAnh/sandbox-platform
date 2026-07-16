# Flezi — Agent Governance & Observability Platform: Requirements (v1)

## Context

Flezi was built as a **developer AI sandbox** (browser VS Code + isolated containers + an LLM
gateway). The market need has shifted: enterprises now have developers spinning up **hundreds of
coding agents** (Claude Code, Cursor, Copilot, Gemini CLI), and **administrators need to monitor and
govern that fleet**. Flezi repositions from "a safe place for a developer to use AI" to a
**monitoring & governance control plane wrapped around coding agents**.

Reference: the AI Operating Model's **Observability & Governance** pillar (Observability/Monitoring,
Evaluation & QA, Continuous Improvement, FinOps/Token Governance) and the broader model highlighting
**Security-Governance-Compliance**, **Observability-Monitoring**, and **Sub-Agent → Sandbox**.

### Scope decisions
1. **v1 pillars:** Observability/Monitoring **+** Security-Governance-Compliance. FinOps/Token,
   Evaluation & QA, and Continuous Improvement are later phases (token accounting is retained but not
   a v1 headline).
2. **Interception:** **LLM-gateway proxy only** in v1 — no agent hooks / OTel SDK. The gateway sees
   prompts/responses/tokens and, for agents whose API carries tool calls (Claude Code
   `tool_use`/`tool_result`), can *partially* reconstruct the agent trajectory — but **cannot** see
   non-LLM shell/filesystem actions.
3. **Sandbox:** retained as an **agent-only isolation/execution mode** ("Sub-Agent → Sandbox"), no
   longer a developer-facing IDE.
4. **Agents:** **multi-agent day one** — the gateway must accept multiple inbound API formats
   (Anthropic exists; add OpenAI-compatible for Cursor/Copilot, Gemini for Gemini CLI).

---

## 1. Vision & positioning

Flezi is the control plane between an enterprise's coding agents and the LLM providers they call.
Every agent points its API base URL at Flezi; Flezi observes, records, and governs all agent LLM
traffic, and can optionally run agents inside isolated sandboxes. Administrators get one pane of
glass over the whole agent fleet: **who** ran **what agent**, against **which model**, **what it
did**, **what it cost**, and **whether it stayed within policy**.

## 2. Situation & problem

- **Agent sprawl** — hundreds of agents spun up ad hoc across teams and machines.
- **No central visibility** — no fleet view of active agents, sessions, models, or spend.
- **No policy enforcement** — no consistent guardrails, budgets, or model allow-lists per team/agent.
- **No audit** — activity scattered across laptops and personal API keys; nothing for compliance.
- **Heterogeneous tooling** — Claude Code, Cursor, Copilot, Gemini CLI each speak different API formats.

## 3. Personas

| Persona | Needs |
|---|---|
| **Platform / Governance Admin** | Owns the fleet; sets policy; watches health & spend. |
| **Security / Compliance Officer** | Audit trail, guardrails, compliance evidence. |
| **FinOps** (secondary in v1) | Cost attribution and budgets. |
| **Developer (agent operator)** | Runs agents; onboards them to Flezi with minimal friction. |

## 4. Functional requirements

### A. Observability & Monitoring

| ID | Requirement |
|----|-------------|
| **A1** | **Universal capture** — every agent's LLM request/response is captured at the gateway across all supported API formats (prompt, response, model, tokens, `tool_use`/`tool_result` when present). |
| **A2** | **Agent / session / run registry** — identify each agent instance, session, user, and team; attach a stable agent identity to every request. |
| **A3** | **Live fleet view** — active agents, sessions, request throughput, error & block rates, in real time. |
| **A4** | **Trajectory reconstruction** — per-session ordered timeline of tool calls/results derived from proxied `tool_use`/`tool_result` blocks. *Limited to what the agent's API exposes.* |
| **A5** | **Spans / traces** — each request→response modeled as a span, grouped by session, in an OTel-compatible schema (emitted from the gateway, not from agent SDKs). |
| **A6** | **Signals & alerts** (basic in v1) — threshold alerts on spend, error rate, blocked-request rate. |
| **A7** | **Session replay / audit view** — full prompt/response + tool timeline for any session. |
| **A8** | **Analytics & reporting** — usage/cost broken down per agent, user, team, model. |

### B. Security, Governance & Compliance

| ID | Requirement |
|----|-------------|
| **B1** | **Identity & access** — per-agent non-human identity (NHI); RBAC (admin/user); short-lived / JIT keys and instant revocation. |
| **B2** | **Guardrails & protection** — retain built-in checks (blocked keywords, PII, max prompt size); add prompt-injection defense and PII **redaction** (not just block). |
| **B3** | **Policy-as-code** — declarative policy scoping model access, allowed tools, egress, and budget per user / team / agent. |
| **B4** | **Approval gates / bounded autonomy** — flag/hold high-risk actions for human approval, to the extent visible in proxied traffic. *Limitation stated.* |
| **B5** | **Immutable audit trail** — append-only, tamper-evident log of all agent traffic and admin actions. |
| **B6** | **Incident response** — instantly suspend/kill an agent or revoke a key; freeze a team. |
| **B7** | **Compliance traceability** — map controls to EU AI Act, ISO/IEC 42001, NIST AI RMF, SOC 2, OWASP Top 10 for LLM Apps, OWASP Agentic, MITRE ATLAS. |

### C. Multi-agent gateway (enabler)

| ID | Requirement |
|----|-------------|
| **C1** | **Multi-format inbound** — accept Anthropic `/v1/messages` (exists), OpenAI-compatible `/v1/chat/completions` (Cursor/Copilot), and Google Gemini (Gemini CLI). |
| **C2** | **Normalized event schema** — translate every inbound format into one internal agent-activity event used by observability and governance. |
| **C3** | **Agent onboarding** — a documented, low-friction path to point any agent's base URL + key at Flezi. |

### D. Agent isolation (retained, agent-only)

| ID | Requirement |
|----|-------------|
| **D1** | **Optional sandbox execution** — run an agent inside an isolated container; no developer IDE. |
| **D2** | **Per-sandbox network policy** — default-deny egress scoped per team/agent. |

## 5. Non-functional requirements

- Scale to **hundreds–thousands of concurrent agents**.
- **Minimal added proxy latency** — the gateway is now on the critical path of every agent request.
- **Configurable retention + PII handling** for stored prompts/responses.
- **Self-hostable** (cloud / on-prem / Kubernetes).
- **High availability** for the gateway.

## 6. Phasing

- **Phase 1 (v1):** A1–A5, A7, A8; B1, B2, B5, B6; C1–C3; D1–D2.
- **Phase 2:** FinOps ($ cost, circuit breakers, showback/chargeback); advanced signals (A6);
  policy-as-code (B3); approval gates (B4); compliance matrix (B7).
- **Phase 3:** Evaluation & QA; Continuous Improvement.

## 7. Out of scope (v1)

Agent hooks / OTel SDK instrumentation; Evaluation & QA; fine-tuning; developer-facing IDE sandboxes.

## 8. Risks & open questions

- **Gateway-only blindness** — cannot observe non-LLM actions (shell/filesystem); trajectory is partial.
- **Multi-format inbound** (OpenAI, Gemini) is real new work in the gateway.
- **PII / retention** — storing full prompts/responses needs a data-handling policy.
- **Tamper-evidence approach** for the audit trail (hash chain vs. WORM store) needs a decision.

## 9. Appendix — reference-diagram → requirement coverage

Every box in the two reference diagrams maps to a requirement ID, with reuse-vs-build and target
phase, so nothing is dropped silently.

### Observability & Governance pillar (Image #2)

| Diagram box | Requirement | Reuse / Build | Phase |
|---|---|---|---|
| Telemetry — Metrics / Logs | A1, A3 | Reuse `TokenUsage`, `pool/metrics` | 1 |
| Telemetry — Traces / Spans (OTel) | A5 | Build (gateway-emitted spans) | 1 |
| Telemetry — Lifecycle Events | A2 | Reuse `SpawnEvent` + registry | 1 |
| Telemetry — Hooks & Intercepts | A1 | Reuse gateway proxy (intercept point) | 1 |
| Analytics — Log Analytics / App Perf | A8 | Extend `usage_report` | 1 |
| Analytics — Session Replay | A7 | Reuse `ChatMessage` | 1 |
| Signals — Proactive Alerts / Drift / SLO-SLI | A6 | Build (basic thresholds v1) | 1→2 |
| Signals — Eval Spans / Agent Trajectory | A4, A5 | Build (from `tool_use`/`tool_result`) | 1 |
| **Evaluation & QA** (all) | — | Deferred | 3 |
| **Continuous Improvement** (all) | — | Deferred | 3 |
| FinOps — Budgeting & Control / Token Budget | B3 (budget) | Reuse `VirtualKey.token_limit` | 1→2 |
| FinOps — Circuit Breakers | B6 | Build | 2 |
| FinOps — Cost per Run/Agent, Unit economics, Showback/Chargeback, Spend Observability | A8 (extended) | Build ($ cost model) | 2 |

### Security-Governance-Compliance (Image #3)

| Diagram box | Requirement | Reuse / Build | Phase |
|---|---|---|---|
| Identity & Access — IAM / RBAC / ABAC | B1 | Reuse users/RBAC | 1 |
| Identity & Access — Agent Identity (NHI) / JIT / Zero Standing Privilege | B1 | Build (JIT/short-lived keys) | 1→2 |
| Protection & Guardrails — Guardrails | B2 | Reuse `GuardrailPolicy` | 1 |
| Protection & Guardrails — Prompt-Injection Defense | B2 | Build | 1 |
| Protection & Guardrails — DLP / PII Redaction / Content Protection | B2 | Build (redaction) | 1 |
| Protection & Guardrails — Bounded Autonomy / Policy-as-Code / Approval Gates | B3, B4 | Build | 2 |
| Security Ops — Red-teaming | B7-adjacent | Deferred | 2→3 |
| Security Ops — Immutable Audit Trail | B5 | Build (append-only + hash chain) | 1 |
| Security Ops — Incident Response | B6 | Build (kill-switch) | 1 |
| Governance & Policy (AI policy, Privacy/GDPR, Responsible AI, Human Oversight) | B7 | Document | 2 |
| Standards & Compliance (EU AI Act, ISO 42001, NIST AI RMF, ISO 27001, SOC 2) | B7 | Document (traceability matrix) | 2 |
| Threat models (OWASP LLM/Agentic/NHI, CSA MAESTRO, MITRE ATLAS) | B7 | Document | 2 |

### Orchestration (Image #3, highlighted)

| Diagram box | Requirement | Reuse / Build | Phase |
|---|---|---|---|
| Sub-Agent — Isolated Context / Scoped / Sandbox | D1, D2 | Reuse OpenSandbox + `Group.network_policy` | 1 |
