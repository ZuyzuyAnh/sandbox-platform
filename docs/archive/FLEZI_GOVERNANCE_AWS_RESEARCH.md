# Flezi — AWS Research (Observability & Governance scope)

AWS managed-service coverage of the four in-scope pillars — Observability (O), Evaluation & QA (E),
Continuous Improvement (I), FinOps / Token Governance (F). Requirement IDs per
[`FLEZI_GOVERNANCE_REQUIREMENTS.md`](./FLEZI_GOVERNANCE_REQUIREMENTS.md). Coverage matrix (20 services
× 26 requirements): `flezi_aws_coverage_matrix.png` (● full · ◐ partial · blank none).

## The one caveat that colours everything

Most AWS eval/monitoring services (**Bedrock Evaluations, SageMaker Clarify/Model Monitor/Ground
Truth**) assume the model runs **on Bedrock or SageMaker**. Flezi's targets are laptop-run coding
agents calling providers directly (Claude Code, Cursor). So AWS covers the pillars well **as a
platform for AWS-hosted models**, but for arbitrary external agents you still ingest via OTel and
build the agent-specific pieces yourself. Read every "full" below through that lens.

## O · Observability & Monitoring — **strong**

- **CloudWatch** (+ **GenAI Observability / Application Signals**) — metrics/logs (O1), dashboards
  (O5), alarms & SLOs (O6); GenAI Observability adds **agent trajectory & eval spans (O7)** for
  Bedrock AgentCore.
- **AWS X-Ray + ADOT (OTel)** — distributed tracing (O2) with OTel ingestion (O1) — the path for
  external agents.
- **Amazon OpenSearch** — log analytics (O3), **session replay (O4)**, dashboards.
- **Amazon Managed Grafana + Managed Prometheus** — the SLO/alerting/dashboard backend (O3/O5/O6).
- **Verdict:** rentable end-to-end for O, especially via ADOT for non-AWS agents.

## E · Evaluation & QA — **moderate (Bedrock-centric)**

- **Bedrock Evaluations** — the anchor: offline/online model eval (E1), **LLM-as-judge (E2)**,
  **human eval (E3)**, and built-in quality/faithfulness metrics incl. RAG eval (E4). Bedrock models
  only.
- **SageMaker Clarify** — quality/bias evaluation (E4); **SageMaker Ground Truth + Amazon A2I** —
  human annotation / review workflows (E3).
- **Gaps:** **agent-behaviour eval (E5), red-team (E6), and A/B experimentation (E7)** have no clean
  managed service — E5/E6 are bespoke; E7 leans on SageMaker Experiments (model-centric, not prompt
  A/B).
- **Verdict:** strong for Bedrock model evals; thin for agent-level and adversarial eval.

## I · Continuous Improvement — **partial**

> **No model training in scope** — fine-tuning/distillation (and the SageMaker/Bedrock training
> services) are excluded. Improvement is prompt/tool and eval-driven.

- **SageMaker Pipelines** — orchestrates **regression CI (I4)**; **SageMaker Experiments** — tracking
  for **prompt/tool refinement (I3)** and regression (I4).
- **Amazon A2I / Ground Truth** — the **HITL feedback (I2)** capture path.
- **Gap:** **trace mining (I1)** — no managed service; build over CloudWatch/OpenSearch traces.
- **Verdict:** thin without the training tail — the SageMaker services here are heavier than a
  no-training, prompt-centric loop needs; OSS (Argilla/MLflow/DVC) is the lighter fit.

## F · FinOps / Token Governance — **strong**

- **AWS Budgets** — **token/cost budgets (F1)** and **budget actions as circuit breakers (F2)**.
- **AWS Cost Explorer + Cost & Usage Report (CUR) + Cost Allocation Tags** — **cost per run/agent
  (F3)** and **show-back/charge-back (F5)**.
- **AWS Cost Categories** — **unit economics (F4)** and cost-centre allocation.
- **Athena + QuickSight** — custom **spend dashboards (F6)** over the CUR.
- **Caveat:** these govern **AWS billing** cleanly; **per-token** attribution for external providers
  needs Bedrock invocation logging *or* your own token metering (this is where OSS LiteLLM/OpenMeter
  fit even on AWS).
- **Verdict:** best-in-class for AWS-billed spend; needs a token-metering shim for non-AWS model spend.

## Takeaway

For this scope AWS is a **stronger fit than for the previous security/gateway scope** — you could rent
most of **O** and **F**, and Bedrock covers a good slice of **E** if models are on Bedrock. The
durable gaps are the **agent-specific** pieces — trajectory/eval spans and agent-behaviour/red-team
eval for *external* agents (O7/E5/E6), trace mining (I1), and **per-token cost attribution for non-AWS
providers**. Those stay Flezi-built (or OSS-filled), regardless of how much AWS you adopt.
