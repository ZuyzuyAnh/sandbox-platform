# Flezi — OSS Tool Scoring

Scores each candidate 1–5 against [`OSS_TOOL_SCORING_RUBRIC.md`](./OSS_TOOL_SCORING_RUBRIC.md), weighted to a 0–5 total. Companion table image: `flezi_oss_tool_scores.png`.

> **Evidence caveat:** scores reflect project knowledge as of early 2026, **not** live OpenSSF Scorecard / GitHub Insights runs. Re-verify **Project Health** and **Security Posture** with live tooling before adoption. Gate-flagged rows need a license/upkeep decision first.

> **Scope note:** Governance & Compliance requirements (B3 policy-as-code, B4 approval gates, B5 immutable audit, B7 compliance) are owned by a separate team, so governance-only tools (OPA, Cedar, immudb) are excluded from this scoring.

**Weights:** Functional Fit 25 · Project Health 20 · Security Posture 20 · Documentation 10 · Operational Fit 15 · Exit Risk 10   →   `weighted = Σ(score×weight)/100` (max 5.0)

## Gate check (do first)

| Tool | License | Gate status |
|---|---|---|
| Langfuse | MIT | pass |
| OpenCTI | Apache-2.0 | pass |
| Presidio | MIT | pass |
| Kong AI GW | Apache-2.0 | pass |
| gVisor | Apache-2.0 | pass |
| Suricata | GPLv2 | note: GPLv2 |
| Firecracker | Apache-2.0 | pass |
| MISP | AGPL-3.0 | note: AGPL copyleft |
| LiteLLM | MIT | pass |
| Portkey GW | MIT | pass |
| Opik | Apache-2.0 | pass |
| E2B | Apache-2.0 | pass |
| Sigma | DRL | pass |
| Arize Phoenix | Elastic v2 (?) | CAUTION: source-available (ELv2) — verify license |
| garak | Apache-2.0 | pass |
| OpenLLMetry | Apache-2.0 | pass |
| NeMo Guardrails | Apache-2.0 | pass |
| LLM Guard | MIT | CAUTION: Protect AI acquired (Palo Alto) — verify upkeep |
| LlamaFirewall | MIT | pass |
| OpenSandbox | in-repo | note: incumbent — already integrated |
| microsandbox | Apache-2.0 | CAUTION: young/small |
| Rebuff | Apache-2.0 | CAUTION: largely inactive |

## Scores

| Rank | Tool | Role | Functional Fit (25) | Project Health (20) | Security Posture (20) | Documentation (10) | Operational Fit (15) | Exit Risk (10) | **Weighted** |
|---|---|---|---|---|---|---|---|---|---|
| 1 | Langfuse | Observability | 5 | 5 | 4 | 5 | 5 | 4 | **4.70** |
| 2 | OpenCTI | Threat intel | 5 | 5 | 4 | 4 | 4 | 5 | **4.55** |
| 3 | Presidio | PII | 5 | 4 | 4 | 5 | 4 | 5 | **4.45** |
| 4 | Kong AI GW | Gateway | 4 | 5 | 4 | 5 | 5 | 4 | **4.45** |
| 5 | gVisor | Sandbox runtime | 4 | 5 | 5 | 4 | 4 | 4 | **4.40** |
| 6 | Suricata | Network IDS | 4 | 5 | 4 | 5 | 4 | 4 | **4.30** |
| 7 | Firecracker | MicroVM | 4 | 5 | 5 | 4 | 3 | 4 | **4.25** |
| 8 | MISP | Threat intel | 5 | 4 | 4 | 4 | 4 | 4 | **4.25** |
| 9 | LiteLLM | Gateway | 4 | 5 | 3 | 4 | 4 | 4 | **4.00** |
| 10 | Portkey GW | Gateway | 4 | 4 | 3 | 4 | 4 | 4 | **3.80** |
| 11 | Opik | Observability | 4 | 4 | 3 | 4 | 4 | 4 | **3.80** |
| 12 | E2B | Agent sandbox | 4 | 4 | 3 | 4 | 4 | 3 | **3.70** |
| 13 | Sigma | Detection rules | 3 | 4 | 4 | 4 | 3 | 5 | **3.70** |
| 14 | Arize Phoenix | Observability | 4 | 4 | 3 | 4 | 4 | 3 | **3.70** |
| 15 | garak | LLM red-team | 4 | 4 | 3 | 4 | 3 | 4 | **3.65** |
| 16 | OpenLLMetry | Instrumentation | 3 | 4 | 3 | 4 | 4 | 5 | **3.65** |
| 17 | NeMo Guardrails | Guardrail | 4 | 4 | 3 | 4 | 3 | 3 | **3.55** |
| 18 | LLM Guard | Guardrail | 4 | 3 | 3 | 4 | 3 | 4 | **3.45** |
| 19 | LlamaFirewall | Guardrail | 4 | 3 | 3 | 3 | 3 | 4 | **3.35** |
| 20 | OpenSandbox | Sandbox (incumbent) | 4 | 3 | 3 | 2 | 3 | 3 | **3.15** |
| 21 | microsandbox | Agent sandbox | 3 | 2 | 3 | 2 | 3 | 4 | **2.80** |
| 22 | Rebuff | Prompt-inj. | 3 | 2 | 2 | 3 | 2 | 4 | **2.55** |

## Evidence notes

- **Langfuse** (Observability, MIT) — 4.70. Purpose-built LLM observability: traces, sessions, replay, evals; very active, large community; Docker/Helm self-host; some EE-gated features.
- **OpenCTI** (Threat intel, Apache-2.0) — 4.55. Modern STIX2-native TIP with ATT&CK/ATLAS mapping; Filigran-backed, very active; Docker/Helm; open standard = easy exit.
- **Presidio** (PII, MIT) — 4.45. Best-in-class PII detection/anonymization; Microsoft-maintained, MS SDL; excellent docs; Docker; fully open standard.
- **Kong AI GW** (Gateway, Apache-2.0) — 4.45. AI plugins on a mature, battle-tested API gateway; Kong Inc + huge community; first-class Helm/operator + OTel; AI-specific depth < LiteLLM.
- **gVisor** (Sandbox runtime, Apache-2.0) — 4.40. Application-kernel sandbox (runsc), OCI-compatible; Google-backed, security-focused; integrates with containerd/K8s.
- **Suricata** (Network IDS, GPLv2) — 4.30. Mature IDS/IPS for malicious-egress detection (ties D2); OISF foundation; excellent docs; Snort-compatible rules.
- **Firecracker** (MicroVM, Apache-2.0) — 4.25. Security-first microVM (powers Lambda/Fargate); AWS-backed, very active; low-level — needs orchestration (Kata/containerd).
- **MISP** (Threat intel, AGPL-3.0) — 4.25. Mature threat-intel platform (feeds, IOC correlation, blocklist export); CIRCL/EU community; Docker/VM; MISP+STIX formats.
- **LiteLLM** (Gateway, MIT) — 4.00. 100+ provider proxy, budgets/keys — purpose-built LLM gateway; BerriAI-backed, weekly+ releases; several 2024–25 CVEs patched fast; Docker+Helm+Prometheus/OTel.
- **Portkey GW** (Gateway, MIT) — 3.80. Open-sourced AI gateway (routing, guardrails, caching, observability); company-backed, active; OpenAI-compatible; edge/worker deploy.
- **Opik** (Observability, Apache-2.0) — 3.80. Comet-backed tracing + eval; newer but active; Docker/Helm; OTel-friendly.
- **E2B** (Agent sandbox, Apache-2.0) — 3.70. Purpose-built agent code-interpreter sandbox (Firecracker-based); company-backed, active; SDK; some cloud coupling.
- **Sigma** (Detection rules, DRL) — 3.70. Portable detection-rule format (SigmaHQ); needs a SIEM backend to execute (sigma-cli converters); open YAML standard.
- **Arize Phoenix** (Observability, Elastic v2 (?)) — 3.70. OTel-native (OpenInference) LLM tracing/eval; Arize-backed, active; ELv2 restricts managed-service resale — fine for internal use, flag for legal.
- **garak** (LLM red-team, Apache-2.0) — 3.65. NVIDIA LLM vulnerability scanner; broad jailbreak/injection probe corpus — the signature source for B8; active; CLI.
- **OpenLLMetry** (Instrumentation, Apache-2.0) — 3.65. Traceloop OTel instrumentation / OpenInference — narrow (span emission only) but pure OTel open standard, trivial exit.
- **NeMo Guardrails** (Guardrail, Apache-2.0) — 3.55. Programmable rails via Colang DSL; NVIDIA-backed, active; powerful but complex; Colang = mild lock-in.
- **LLM Guard** (Guardrail, MIT) — 3.45. Rich input/output scanners (PII, injection, toxicity); acquisition-era activity uncertain; Python lib/API + Docker.
- **LlamaFirewall** (Guardrail, MIT) — 3.35. Meta PromptGuard + AlignmentCheck + CodeShield for agents; new (2025), moderate activity/docs; Python lib.
- **OpenSandbox** (Sandbox (incumbent), in-repo) — 3.15. Already wired into Flezi (spawn path); low-friction incumbent; external project health/docs thin; owned integration.
- **microsandbox** (Agent sandbox, Apache-2.0) — 2.80. Self-hostable microVM sandbox for AI code; new, small community, emerging docs; open.
- **Rebuff** (Prompt-inj., Apache-2.0) — 2.55. Prompt-injection detection only; repo largely dormant since ~2023–24; narrow; would need forking to rely on.
