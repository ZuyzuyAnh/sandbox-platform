# Flezi — OSS Research (Observability & Governance scope)

Open-source coverage of the four in-scope pillars — Observability (O), Evaluation & QA (E),
Continuous Improvement (I), FinOps / Token Governance (F). Requirement IDs per
[`FLEZI_GOVERNANCE_REQUIREMENTS.md`](./FLEZI_GOVERNANCE_REQUIREMENTS.md). Coverage matrix (22 tools ×
26 requirements): `flezi_oss_coverage_matrix.png` (● full · ◐ partial · blank none).

## O · Observability & Monitoring

- **Langfuse** — the broadest single tool: OTel-compatible tracing (O1/O2), session replay (O4),
  dashboards (O5), plus datasets/evals and cost tracking. Strong anchor for O **and** E/F.
- **Arize Phoenix** — OTel-native (OpenInference), best for **agent trajectory & eval spans (O7)** and
  built-in evals; Opik (Comet) is the close Apache-2.0 alternative with strong CI ergonomics.
- **OpenTelemetry Collector + OpenLLMetry / OpenInference** — the vendor-neutral instrumentation
  layer feeding O1/O2/O7; treat as the ingestion substrate, not a UI.
- **Grafana Stack (Loki/Grafana/Tempo/Mimir)** — the metrics/logs/traces backend for **analytics
  (O3), dashboards (O5), and SLO/alerting (O6)** that LLM-specific tools under-serve.
- **Recommended O core:** Langfuse (LLM traces + replay + eval spans) **on top of** the Grafana Stack
  (infra metrics, SLO, alerting), instrumented via OTel/OpenLLMetry. Phoenix if O7 trajectory depth
  is the priority.

## E · Evaluation & QA

- **DeepEval** — the most complete eval framework: LLM-as-judge (E2), hallucination/faithfulness
  (E4), agent/trajectory eval (E5), red-team (E6), and **pytest-style regression CI (E8)**.
- **promptfoo** — strongest for **A/B experimentation (E7), red-team (E6), and benchmark/CI (E8)**;
  config-driven, easy to gate in CI.
- **Ragas / TruLens** — faithfulness & groundedness specialists (E4); TruLens adds feedback functions.
- **Giskard / Evidently** — test suites + **drift/quality monitoring** (bridges E and O6).
- **garak** — dedicated LLM red-team probes (E6).
- **Human eval (E3):** **Argilla** (feedback + preference collection) and **Label Studio** (general
  annotation) — both also feed the Continuous-Improvement loop.
- **Recommended E core:** DeepEval (offline/online + CI) + promptfoo (experiments/red-team) + Ragas
  (faithfulness) + Argilla (human eval), with datasets versioned in **DVC** and experiments tracked
  in **MLflow**.

## I · Continuous Improvement

> **No model training in scope** — improvement here is prompt/tool engineering and eval-driven, not
> weight updates. Fine-tune trigger (I5) and training tools (LLaMA-Factory/Axolotl) are excluded, as
> is a preference store (an RLHF/DPO artifact).

- **Argilla** — the anchor: **HITL feedback capture (I2)**, feeding trace-mined failures back into
  eval-set curation and prompt refinement.
- **MLflow** — experiment tracking + prompt registry supporting **prompt/tool refinement (I3)**;
  **DVC** versions the datasets that gate **regression (I4)**.
- **Honest gap:** **I1 (trace mining)** and **I4 (regression catch)** have *no* full-coverage tool —
  they are orchestration/process built on the tracing store (Langfuse/Phoenix) + eval CI (DeepEval).
- **Recommended I core:** Argilla + MLflow + DVC, closing the loop from Langfuse traces → curated
  datasets → eval regression → **prompt/tool refinement**; trace-mining logic is Flezi-built glue.

## F · FinOps / Token Governance

- **LiteLLM** — proxy-side **token budgets (F1), budget-triggered circuit breakers (F2), and per-key/
  user/team spend (F3/F5)**. The enforcement point (assuming Flezi consumes the gateway stream).
- **OpenMeter** — **usage metering, unit economics (F4), and show-back/charge-back (F5)**; the billing-
  grade backbone for cost attribution.
- **Helicone / Langfuse** — per-request/per-trace cost capture and **spend dashboards (F6)**.
- **OpenCost / Kubecost** — infra-cost dimension for **unit economics (F4)** (compute alongside token).
- **Recommended F core:** LiteLLM (budgets + circuit breakers) + OpenMeter (metering/charge-back) +
  Langfuse/Helicone dashboards. Requires a maintained per-model pricing table.

## Cross-pillar recommendation

A tight OSS stack covering all four pillars: **Langfuse** (O + eval spans + cost) · **Grafana Stack +
OTel** (O infra/SLO) · **DeepEval + promptfoo + Ragas** (E) · **Argilla + MLflow + DVC** (E/I data &
experiments) · **LiteLLM + OpenMeter** (F). Trace-mining (I1) and regression-catch (I4) orchestration
remain Flezi-built glue over these tools. No training tools — continuous improvement is prompt/tool
and eval-driven only.

> **Caveat:** tool capabilities move fast in this space; verify current eval/monitoring feature sets
> and OTel GenAI-semconv support before committing. Positioning reflects knowledge as of 2026.
