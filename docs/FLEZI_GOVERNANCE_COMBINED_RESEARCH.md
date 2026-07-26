# Flezi — Combined OSS + AWS Research (Observability & Governance scope)

One matrix, both sources: 21 open-source tools **and** 19 AWS managed services scored against the same
25 requirements (O/E/I/F; no model-training). Requirement IDs per
[`FLEZI_GOVERNANCE_REQUIREMENTS.md`](./FLEZI_GOVERNANCE_REQUIREMENTS.md).

**Matrix:** `flezi_combined_coverage_matrix.png` — **blue = OSS, orange = AWS** (dark = full, light =
partial). OSS rows on top, AWS rows below the divider. Reading a column top-to-bottom shows, for each
requirement, whether the stronger coverage is **build (OSS)** or **rent (AWS)**.

## How to read it: build vs rent, per pillar

| Pillar | OSS strength | AWS strength | Call |
|---|---|---|---|
| **O · Observability** | LLM-native traces, replay, eval spans (Langfuse/Phoenix) | Infra metrics/logs/dashboards/SLO at scale (CloudWatch, Managed Grafana, OpenSearch) | **Hybrid** — OSS for LLM/agent traces, AWS for infra telemetry backbone |
| **E · Evaluation & QA** | Deep, agent-aware, red-team, CI-native (DeepEval, promptfoo, Ragas) | Bedrock Evaluations only, and Bedrock-hosted models only | **OSS** — AWS eval assumes Bedrock; external agents need OSS |
| **I · Continuous Improvement** | Feedback + datasets + experiment tracking (Argilla, MLflow, DVC) | SageMaker (heavier, training-oriented) | **OSS** — lighter fit for a no-training, prompt-centric loop |
| **F · FinOps / Token** | Per-**token** budgets, circuit breakers, metering (LiteLLM, OpenMeter) | Best-in-class **billing** FinOps (Budgets, Cost Explorer, CUR) | **Hybrid** — AWS for AWS-billed spend, OSS for per-token attribution across providers |

## The decisive split

- **AWS is billing-centric; OSS is token-centric.** AWS FinOps (F) governs *AWS-account* spend
  superbly, but per-**token** cost per agent/run for **external** providers (Anthropic, OpenAI) needs
  LiteLLM/OpenMeter even on AWS. This is the clearest "OSS fills an AWS gap" case in the matrix.
- **AWS eval is Bedrock-gated.** Bedrock Evaluations is strong (E1–E4, LLM-as-judge, human eval) but
  only for **Bedrock-hosted** models. Flezi's targets are laptop-run coding agents calling providers
  directly — so **E is an OSS story** (DeepEval + promptfoo + Ragas), with agent-behaviour (E5) and
  red-team (E6) having **no AWS managed service at all**.
- **Observability is the true hybrid.** AWS owns the scalable metrics/logs/SLO backbone (O3/O5/O6);
  OSS owns LLM-native tracing, session replay, and **agent trajectory / eval spans (O7)** — where AWS
  is thin outside Bedrock AgentCore. Wire agent traces (OSS/OTel) into the AWS telemetry plane.
- **Gaps neither side fills:** **I1 trace mining** and **I4 regression catch** have no full-coverage
  row in either block — Flezi-built orchestration over whatever tracing + eval stack is chosen.

## Recommended hybrid stack

- **O:** Langfuse (LLM traces, replay, eval spans, cost) + **OTel/ADOT** into either the **Grafana
  Stack** (self-host) **or CloudWatch/Managed Grafana** (on AWS) for infra metrics/SLO/alerting.
- **E:** DeepEval (evals + CI) + promptfoo (A/B + red-team) + Ragas (faithfulness) + Argilla (human
  eval). Add Bedrock Evaluations **only** for Bedrock-hosted models.
- **I:** Argilla + MLflow + DVC; trace-mining (I1) and regression-catch (I4) are Flezi glue.
- **F:** LiteLLM (token budgets + circuit breakers) + OpenMeter (metering, charge-back) for
  per-token spend; AWS Budgets + Cost Explorer + CUR for AWS-account spend. Reconcile the two.

**Bottom line:** rent the *infrastructure* planes from AWS (telemetry backbone, billing FinOps);
build the *LLM/agent-specific* planes with OSS (tracing detail, evaluation, per-token cost,
improvement loop). The matrix shows the seam: the E and I columns are almost entirely blue.

> **Caveat:** coverage reflects knowledge as of 2026 and moves fast; verify eval/observability feature
> sets and OTel GenAI-semconv support before committing.
