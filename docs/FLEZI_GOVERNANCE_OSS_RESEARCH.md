# Flezi Governance Platform — Open-Source Building Blocks (Research)

Maps mature open-source projects to the requirements in
[`FLEZI_GOVERNANCE_REQUIREMENTS.md`](./FLEZI_GOVERNANCE_REQUIREMENTS.md) (IDs A1–A8, B1–B7, C1–C3,
D1–D2). Goal: **adopt where a project already solves a requirement; build only the glue.**
Researched July 2026 — licenses and project status change; re-verify before committing.

## TL;DR — key takeaways

1. **You are already standing on two of the biggest pieces.** The codebase uses **LiteLLM**, whose
   proxy already provides virtual keys, per-team budgets, spend tracking, 100+ provider/format
   normalization, and guardrail hooks. Much of **WS1 (multi-format gateway)** and **WS4 (budgets)**
   is configuration, not new code.
2. **Portkey's gateway went fully open-source (Apache-2.0) in March 2026** — it bundles guardrails,
   PII redaction, jailbreak detection, budget controls, and observability at the gateway layer. It
   overlaps heavily with WS1/WS4 and is worth a serious build-vs-adopt evaluation against LiteLLM.
3. **Do not build the observability store from scratch.** **Langfuse** (MIT, self-hostable) already
   delivers sessions, traces/spans, agent trajectory, and session replay via OpenTelemetry — i.e.
   most of **A1–A5, A7, A8 / WS2–WS3**.
4. **Guardrails/PII/prompt-injection are solved libraries** — **LLM Guard** + **Presidio** cover B2.
5. **Policy-as-code is a solved category** — **OPA (Rego)** or **AWS Cedar** for B3/B4.
6. The **OTel GenAI semantic conventions are still "Development" status** (mid-2026) — usable as the
   span schema target for A5, but expect attribute churn; **OpenInference** is richer for agents today.
7. **Isolation:** keep OpenSandbox; the hardening path is **Firecracker** or **gVisor**. Avoid
   **Daytona** — its OSS repo was archived when it went closed-source (June 2026).

---

## 1. Gateway, routing, keys & budgets — C1, C2, C3, B1(budget)

| Project | License | Self-host | Covers | Notes |
|---|---|---|---|---|
| **LiteLLM** | MIT (core) | Yes | C1, C2, B1, A1, A8 | Already in the stack. Virtual keys, per-team budgets, spend logs, 100+ providers, format translation, guardrail hooks. SSO/advanced governance are paid. |
| **Portkey Gateway** | Apache-2.0 (since Mar 2026) | Yes | C1, C2, B1, B2, A1 | Guardrails + PII redaction + jailbreak detection + budgets + observability at gateway. Strong all-in-one; evaluate vs LiteLLM. |
| **Kong AI Gateway** | OSS core (PII/SSO enterprise-only) | Yes | C1, B1 | Powerful if you already run Kong; heavy otherwise; PII redaction is paid. |

**Recommendation:** stay on **LiteLLM** (lowest switching cost, already integrated) and treat
Portkey-OSS as the fallback if you need its built-in guardrail suite. Either way, the "normalized
event schema" (C2/WS2) rides on top of the gateway's already-normalized request objects.

## 2. Observability, tracing, session replay — A1–A8 / WS2, WS3

| Project | License | Self-host | Covers | Notes |
|---|---|---|---|---|
| **Langfuse** | MIT | Yes (Postgres + ClickHouse) | A1, A2, A4, A5, A7, A8 | Best fit. Sessions, spans, agent-trajectory tracing, replay, prompt mgmt; OTel-native; ~5-min Docker setup. |
| **Opik** (Comet) | Apache-2.0 | Yes | A1, A5, A7, A8 | Fully OSS, no feature gating; tracing + evals. |
| **Arize Phoenix** | OSS | Yes (local mode) | A4, A5, A6 | OTel/OpenInference; strong agent + eval tracing. |
| **OpenLLMetry** (Traceloop) | Apache-2.0 | n/a (instrumentation) | A5 | OTel GenAI instrumentation; broad provider coverage. |
| **OpenInference** (Arize) | Apache-2.0 | n/a (schema/instr.) | A4, A5 | Richer agent/RAG payloads than OTel GenAI today. |

**Schema note (A5):** OpenTelemetry **GenAI + MCP semantic conventions are still in "Development"**
as of mid-2026 (no stabilization timeline). Emit spans in that shape as the long-term target, but
pin a version and expect churn; OpenInference is the pragmatic near-term choice for agent detail.

**Recommendation:** adopt **Langfuse** as the observability backend rather than building the
`AgentEvent`/span store in WS2/WS3 from scratch. Flezi's gateway emits OTel/Langfuse traces per
request; the fleet dashboard can either use Langfuse's UI or query its API for a Flezi-branded view.

## 3. Guardrails, PII redaction, prompt-injection — B2

| Project | License | Covers | Notes |
|---|---|---|---|
| **LLM Guard** (Protect AI) | MIT | B2 | 15 input + 20 output scanners: prompt injection, PII, secrets, toxicity. Drop-in before/after the model. |
| **Microsoft Presidio** | MIT | B2 (PII) | Best-in-class PII **detection + redaction/anonymization**; pairs with LLM Guard. |
| **NVIDIA NeMo Guardrails** | Apache-2.0 | B2, B4 | Programmable "rails"; better as app-level flow control than a gateway filter. |
| **LlamaFirewall** (Meta) | OSS | B2, B4 | Agent-focused guardrail system (prompt-injection / alignment checks) — newer, agent-native. |
| **Rebuff** | Apache-2.0 | B2 | Dedicated prompt-injection detection. |

**Recommendation:** **LLM Guard (scanners) + Presidio (PII redaction)** invoked inline in the
gateway. This is the concrete implementation of the "add prompt-injection defense + PII redaction"
part of WS4.

## 4. Policy-as-code & approval gates — B3, B4

| Project | License | Covers | Notes |
|---|---|---|---|
| **Open Policy Agent (OPA/Rego)** | Apache-2.0 (CNCF) | B3, B4 | Deterministic Policy Decision Point in front of model/tool calls; versioned, auditable policies. |
| **AWS Cedar** | Apache-2.0 | B3, B4 | Readable, formally verified; strong for compliance artifacts / type-safe policy. |

Pattern: a **Policy Enforcement Point (PEP)** in the gateway calls OPA/Cedar (the PDP) to allow/deny
per model, tool, egress, and budget — "the permission-slip pattern." Policy-as-code can also emit
compliance-mapped decision logs (EU AI Act / NIST RMF), which feeds B7.

**Recommendation:** **OPA/Rego** for flexible data-heavy policy joins, or **Cedar** if compliance
verifiability is the priority. Defer to Phase 2 per the plan.

## 5. Immutable audit trail — B5

| Approach | License | Notes |
|---|---|---|
| **Hash-chain in Postgres** | (build) | Each audit row stores `hash(prev_hash + payload)`; cheapest, no new infra; verifiable via a re-compute endpoint. Matches the plan's WS5. |
| **immudb** | Apache-2.0 | Purpose-built tamper-evident/immutable DB with cryptographic verification; adds a component but stronger guarantees. |
| **OPA/Cedar decision logs** | Apache-2.0 | Cryptographically signed policy-decision logs mapped to regulatory controls. |

**Recommendation:** start with the **Postgres hash-chain** (WS5) for v1; graduate to **immudb** if an
auditor requires independent tamper-evidence.

## 6. Agent isolation / sandbox — D1, D2

| Project | License | Covers | Notes |
|---|---|---|---|
| **Firecracker** | Apache-2.0 | D1, D2 | microVM per sandbox; own kernel; strongest isolation (~150 ms boot). Prevents cross-sandbox escapes. |
| **gVisor** | Apache-2.0 | D1, D2 | User-space kernel; sub-second cold start; GPU-friendly; good balance. |
| **E2B** | OSS SDK (Firecracker) | D1 | Agent-purpose sandbox SDK; fast boot, full Linux. |
| **microsandbox** | Apache-2.0 | D1 | Lightweight Rust server/CLI for running untrusted code or an image + command. |
| **OpenSandbox** | (in repo) | D1, D2 | Current isolation layer; keep for v1. |
| ~~Daytona~~ | archived | — | Went closed-source June 2026; OSS repo archived/unmaintained — **avoid**. |

**Recommendation:** keep **OpenSandbox** for v1 (WS6); if isolation must be hardened for untrusted
agent code, move the runtime to **Firecracker** or **gVisor**.

## 7. Compliance traceability — B7

Not a tooling problem — a **mapping/documentation** effort (EU AI Act, ISO/IEC 42001, NIST AI RMF,
SOC 2, OWASP LLM/Agentic/NHI, MITRE ATLAS). OPA/Cedar decision logs (§4) and the audit chain (§5)
provide the machine-generated evidence those controls reference. Phase 2.

---

## Recommended OSS stack per workstream

| Workstream | Adopt (OSS) | Build (glue) |
|---|---|---|
| **WS1** Multi-format gateway (C1/C2) | LiteLLM (in place) / Portkey-OSS | Extra inbound routes + normalization config |
| **WS2** Event schema + registry (A1/A2/A5) | Langfuse (traces/sessions) | Emit gateway→Langfuse spans; agent/session IDs |
| **WS3** Observability APIs + dashboard (A3/A4/A7/A8) | Langfuse UI/API; Phoenix optional | Flezi-branded fleet view over Langfuse data |
| **WS4** Guardrails + governance (B1/B2/B6) | LLM Guard + Presidio; LiteLLM budgets | Inline invocation + kill-switch enforcement |
| **WS4/Phase 2** Policy-as-code (B3/B4) | OPA/Rego or Cedar | PEP in gateway calling the PDP |
| **WS5** Immutable audit (B5) | Postgres hash-chain → immudb | Chain writer + verify endpoint |
| **WS6** Sandbox (D1/D2) | OpenSandbox → Firecracker/gVisor | Agent-only launch + egress policy |
| **WS7** Compliance (B7) | OPA/Cedar logs as evidence | Control→standard mapping doc |

## Honest implication for the build plan

Adopting **LiteLLM + Langfuse + LLM Guard/Presidio** would replace large parts of WS1–WS4 with
integration rather than green-field code. The differentiated Flezi work becomes: (a) the
**agent/team/run identity + fleet dashboard** stitched over these tools, (b) **inline governance +
kill-switch** in the gateway, (c) the **tamper-evident audit chain**, and (d) **agent-only sandbox**
execution. Recommend a short build-vs-adopt spike (LiteLLM+Langfuse wired end-to-end with one
real agent) before committing to the custom `AgentEvent` store in WS2.

## Sources

- [Open-source LLM gateways compared](https://blog.openziti.io/comparing-open-source-llm-gateways) ·
  [Best LLM gateways 2026](https://contabo.com/blog/best-llm-gateways/) ·
  [Portkey buyers guide](https://portkey.ai/buyers-guide/ai-gateway-solutions)
- [Best LLM observability tools 2026 (Firecrawl)](https://www.firecrawl.dev/blog/best-llm-observability-tools) ·
  [Open-source LLM observability (PostHog)](https://posthog.com/blog/best-open-source-llm-observability-tools) ·
  [Langfuse alternatives 2026 (Laminar)](https://laminar.sh/article/langfuse-alternatives-2026)
- [LLM Guard](https://appsecsanta.com/llm-guard) ·
  [AI guardrails platforms 2026](https://www.getmaxim.ai/articles/best-ai-guardrails-platforms-in-2026/) ·
  [PII redaction APIs for LLMs](https://grepture.com/compare/best-pii-redaction-apis-for-llms) ·
  [LlamaFirewall (arXiv)](https://arxiv.org/pdf/2505.03574)
- [Policy engines: OPA vs Cedar vs Zanzibar (Permit.io)](https://www.permit.io/blog/policy-engines) ·
  [Policy-as-code for agents (OPA/Rego)](https://tianpan.co/blog/2026-04-25-policy-as-code-agent-permissions-opa-rego) ·
  [OPA for AI agents (CodiLime)](https://codilime.com/blog/why-use-open-policy-agent-for-your-ai-agents/)
- [OTel GenAI semantic conventions](https://opentelemetry.io/docs/specs/semconv/gen-ai/gen-ai-spans/) ·
  [GenAI observability with OTel](https://opentelemetry.io/blog/2026/genai-observability/) ·
  [OpenInference vs OTel GenAI (Arthur)](https://www.arthur.ai/column/openinference-vs-opentelemetry-genai-conventions-agent-tracing)
- [AI agent sandboxing 2026 (amux)](https://amux.io/guides/ai-agent-sandboxing/) ·
  [Sandboxed code execution: E2B vs Modal vs Daytona](https://agentmarketcap.ai/blog/2026/04/10/sandboxed-code-execution-ai-agents-e2b-modal-daytona) ·
  [E2B alternatives (Beam)](https://www.beam.cloud/blog/best-e2b-alternatives)
