# Flezi — Observability & Governance Platform: Requirements (v2, narrowed scope)

## Context

Flezi repositions to the **Observability & Governance** column of the AI Operating Model — the
"pane of glass" over an enterprise's fleet of coding agents. Scope is narrowed to the **four
sub-pillars** in that column and nothing else:

1. **Observability / Monitoring** — telemetry, analytics, signals.
2. **Evaluation & QA** — offline/online evals, LLM-as-judge, red-team, eval pipeline.
3. **Continuous Improvement** — learn from production, refine, trigger fine-tunes.
4. **FinOps / Token Governance** — budgets, circuit breakers, cost attribution, spend visibility.

### Scope decisions
1. **In scope:** the four pillars above (O, E, I, F).
2. **Out of scope (owned elsewhere):** Security-Governance-Compliance (identity, guardrails, audit,
   policy, threat-intel), the **AI Gateway / Session Manager**, Multi-agent Orchestration, and
   agent **Isolation / Sandbox**. Guardrails are referenced only as an *integration target* for
   Eval-to-guardrail.
3. **Telemetry source:** agents' LLM traffic and lifecycle events are **ingested** — via the
   existing gateway's logging callbacks and/or OTel instrumentation. Flezi does **not** build the
   gateway here; it consumes its stream.
4. **Standard:** **OpenTelemetry** (GenAI semantic conventions) is the telemetry backbone; evals and
   cost attach to spans.

---

## 1. Vision & positioning

Flezi is the **observability, evaluation, and cost-governance control plane** for an enterprise's
coding agents. Every agent's traffic and lifecycle events flow in as OTel telemetry; Flezi turns that
into fleet dashboards, quality evaluations, a continuous-improvement loop, and per-agent cost
governance. One question answered for the whole fleet: **is each agent healthy, correct, improving,
and within budget?**

## 2. Situation & problem

- **No fleet telemetry** — no unified metrics/logs/traces across heterogeneous coding agents.
- **No quality signal** — no systematic way to measure hallucination, task success, or regressions.
- **No improvement loop** — production failures are not mined back into prompt/tool/model refinement.
- **No cost governance** — token spend is invisible and unbudgeted per agent/team/run.
- **Fragmented tooling** — tracing, eval, and FinOps live in separate, disconnected tools.

## 3. Personas

| Persona | Needs |
|---|---|
| **Platform / Observability Admin (IT)** | Fleet health, telemetry, dashboards, SLOs, alerts. |
| **AI Quality / Eval Engineer (PSI)** | Evals, LLM-as-judge, red-team, regression gating. |
| **ML / Improvement Engineer (PSI)** | Trace mining, feedback loops, prompt/model refinement. |
| **FinOps Analyst (PSI)** | Token budgets, cost attribution, show-back/charge-back. |

## 4. Functional requirements

### O. Observability & Monitoring

| ID | Requirement |
|----|-------------|
| **O1** | **Telemetry capture** — ingest metrics, logs, and traces/spans in **OTel** form; lifecycle events; hooks & intercepts from every agent. |
| **O2** | **Distributed tracing** — each request→response modeled as a span, grouped into sessions/runs; OTel GenAI semantic conventions. |
| **O3** | **Log & performance analytics** — log analytics plus agent/application performance metrics (latency, throughput, error rate). |
| **O4** | **Session replay** — full prompt/response + tool timeline for any session. |
| **O5** | **Dashboards** — fleet, per-agent, and per-session dashboards. |
| **O6** | **Signals & alerting** — proactive alerts, SLO/SLI tracking on latency/error/quality. |
| **O7** | **Agent trajectory & eval spans** — reconstruct the multi-step agent trajectory and emit eval spans on the trace. |

### E. Evaluation & QA

| ID | Requirement |
|----|-------------|
| **E1** | **Offline & online evals** — run evaluations on curated datasets (offline) and on sampled live traffic (online). |
| **E2** | **LLM-as-judge** — model-graded scoring of responses. |
| **E3** | **Human evaluation** — human review / annotation workflows for gold judgments. |
| **E4** | **Hallucination / faithfulness** — groundedness and correctness scoring. |
| **E5** | **Trajectory / agent-behavior eval** — evaluate multi-step behavior, tool selection, task success. |
| **E6** | **Red-team / adversarial eval** — probe for jailbreaks, unsafe or off-policy outputs. |
| **E7** | **Experimentation** — A/B testing and canary rollout of prompts/models. |
| **E8** | **Golden sets, benchmarks & regression CI** — curated datasets, benchmark suites, eval gating in CI. Includes **Eval-to-guardrail** hand-off (failing patterns exported to the guardrail owner). |

### I. Continuous Improvement

| ID | Requirement |
|----|-------------|
| **I1** | **Trace mining** — mine production traces for failure patterns and improvement candidates. |
| **I2** | **HITL feedback capture** — capture human-in-the-loop feedback (ratings/corrections) to curate eval sets and guide refinement. |
| **I3** | **Prompt / tool refinement** — iterate prompts and tool definitions from evals + feedback. |
| **I4** | **Regression catch** — detect quality regressions between versions (loops back to E8). |

> **No model training in scope.** Fine-tuning / distillation ("Fine-tune Trigger" in the reference
> diagram) is excluded — continuous improvement here is **prompt/tool engineering and eval-driven**,
> not weight updates. A preference store (an RLHF/DPO training artifact) is likewise out of scope.

### F. FinOps / Token Governance

| ID | Requirement |
|----|-------------|
| **F1** | **Token budgets** — per agent / team / user token budgets. |
| **F2** | **Circuit breakers** — auto-cutoff when a budget or spend threshold is breached. |
| **F3** | **Cost per run / per agent** — attribute token cost to runs, agents, and models. |
| **F4** | **Unit economics** — cost per task/outcome and efficiency metrics. |
| **F5** | **Show-back / charge-back** — allocate spend to teams / cost centers. |
| **F6** | **Spend observability** — spend dashboards, trends, and forecasts. |

## 5. Non-functional requirements

- Scale to **hundreds–thousands of concurrent agents** and high-cardinality telemetry.
- **OTel-native** ingestion; vendor-neutral storage; open export formats.
- **Configurable retention + PII handling** for stored prompts/responses/traces.
- **Self-hostable** (cloud / on-prem / Kubernetes).
- Evals and cost attribution add **minimal overhead** to the live path (sample, don't block).

## 6. Phasing

- **Phase 1:** O1–O7; F1, F3, F6; E1, E2, E4, E8.
- **Phase 2:** E3, E5, E6, E7; F2, F4, F5; I1–I4.
- **Phase 3:** advanced online-eval + automated prompt/tool refinement.

## 7. Out of scope

Security-Governance-Compliance; AI Gateway / Session Manager; Multi-agent Orchestration; agent
Isolation / Sandbox; model serving / inference runtime; **LLM training / fine-tuning / distillation**
(no model training in this project). (Owned by other teams; Flezi integrates with their telemetry and
guardrail interfaces.)

## 8. Risks & open questions

- **OTel GenAI semantic conventions** are still evolving — pin a version; treat the internal event
  schema as stable and the OTel mapping as a thin adapter.
- **Eval cost & latency** — online evals and LLM-as-judge add token cost; must sample and run async.
- **Cost-attribution fidelity** — accurate cost per run/agent depends on token counts + current price
  tables per provider/model; needs a maintained pricing source.
- **Telemetry hand-off contract** with the Gateway team (what fields arrive, at what granularity).

## 9. Appendix — Image #5 box → requirement coverage

Every box in the Observability & Governance column maps to a requirement ID.

| Sub-pillar | Diagram box | Requirement |
|---|---|---|
| Observability | Telemetry: Metrics / Logs / Traces-Spans (OTel) | O1, O2 |
| Observability | Telemetry: Lifecycle Events / Hooks & Intercepts | O1 |
| Observability | Analytics: Log Analytics / App Performance | O3 |
| Observability | Analytics: Session Replay / Dashboards | O4, O5 |
| Observability | Signals: Proactive Alerts / Drift / SLO-SLI | O6 |
| Observability | Signals: Eval Spans / Agent Trajectory | O7 |
| Evaluation & QA | Methods: Offline/Online Evals / LLM-as-judge / Human Eval | E1, E2, E3 |
| Evaluation & QA | Targets: Hallucination-Faithfulness / Trajectory-Agent / Red-team | E4, E5, E6 |
| Evaluation & QA | Pipeline: A/B & Canary / Eval-to-guardrail / Golden Sets / Benchmarks / Regression CI | E7, E8 |
| Continuous Improvement | Learn: Trace mining / HITL Feedback | I1, I2 |
| Continuous Improvement | Learn: Feedback / Preference Store | *out of scope (training artifact)* |
| Continuous Improvement | Refine: Prompt/Tool refine / Regression catch | I3, I4 |
| Continuous Improvement | Refine: Fine-tune Trigger | *out of scope (no model training)* |
| FinOps / Token | Budgeting & Control: Token Budget / Circuit Breakers | F1, F2 |
| FinOps / Token | Visibility: Cost per Run/Agent / Unit economics / Show-back-Chargeback / Spend Observability | F3, F4, F5, F6 |
