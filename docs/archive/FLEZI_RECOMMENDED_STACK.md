# Flezi — Recommended OSS Stack

The highest-scored open-source toolset that covers the in-scope requirements. Built as a
**weighted set-cover**: for each requirement, take the highest-scored tool that covers it fully
(per [`FLEZI_OSS_TOOL_SCORING.md`](./FLEZI_OSS_TOOL_SCORING.md)), reusing tools across requirements
to keep the set minimal.

> **Scope:** Governance & Compliance (B3 policy-as-code, B4 approval gates, B5 immutable audit,
> B7 compliance traceability) is **owned by a separate team** and out of scope here — so OPA, Cedar,
> and immudb are no longer part of the stack. Remaining requirements: A1–A8, B1, B2, B6, B8, C1–C3,
> D1–D2 (17 total).

**Result:** 6 core tools (avg score **4.28**) cover **14 of 17** requirements fully. A6 and B6 have no
full-coverage OSS anywhere and are Flezi build items; D2 is Flezi's owned network policy. Coverage
picture: `flezi_chosen_stack_matrix.png`.

## Stack

| # | Tool | Score | Role | Requirements (● full) |
|---|---|---|---|---|
| 1 | **LiteLLM** | 4.00 | Gateway / interception hub | ● C1, C2, C3, B1, A1, A8 · ◐ A6, B6 |
| 2 | **Langfuse** | 4.70 | Observability | ● A1, A2, A3, A4, A5, A7, A8 · ◐ A6 |
| 3 | **OpenCTI** | 4.55 | Threat intelligence | ● B8 · ◐ A6 |
| 4 | **Presidio** | 4.45 | PII detection / redaction | ● B2 (PII) |
| 5 | **gVisor** | 4.40 | Sandbox runtime | ● D1 · ◐ D2 |
| 6 | **NeMo Guardrails** | 3.55 | Prompt-injection / jailbreak rails | ● B2 (injection) |
| + | **garak** | 3.65 | LLM red-team → B8 signature source | seeds B8, ◐ B2 |
| + | **Suricata** | 4.30 | Egress IDS | ◐ D2 (network monitoring) |

Items 7–8 are optional-but-recommended: garak supplies the attack corpus that keeps OpenCTI's B8
signatures current; Suricata backstops D2 egress monitoring.

## Coverage — 17 in-scope requirements

**Fully covered (14):** A1 A2 A3 A4 A5 A7 A8 · B1 B2 B8 · C1 C2 C3 · D1

**No full OSS coverage — Flezi build / own (3):**

| Req | Why no tool | Flezi's path | Phase |
|---|---|---|---|
| **A6** Signals & alerts | best is partial (Langfuse / OpenCTI / Suricata) | build threshold alerts on the event stream | 1→2 |
| **B6** Incident / kill-switch | no tool does it; gateway is the enforcement point | build kill endpoint in the LiteLLM proxy path | 1 |
| **D2** Per-sandbox network policy | full only via the owned integration | Flezi's `Group.network_policy` (+ gVisor / Suricata partial) | 1 |

## Judgment calls (need sign-off)

1. **LiteLLM over Kong for the gateway.** Kong scores higher (4.45 vs 4.00) but only *partially* covers
   **C2 (normalized event schema)**, which the whole architecture converges on. LiteLLM covers C2 fully
   and is already the incumbent provider-forwarder. Alternative: Kong for a more battle-tested gateway,
   building C2 normalization yourself.
2. **gVisor over the OpenSandbox incumbent for D1.** gVisor scores 4.40 (Google-backed, security-first)
   vs OpenSandbox 3.15, but **full D2 (per-sandbox egress policy)** lives in the OpenSandbox integration
   (really Flezi's `Group.network_policy`). Cleanest path: run **gVisor as the OCI runtime under the
   existing spawn / network-policy layer** — gVisor isolation for D1, owned enforcement for D2.
   Zero-rework alternative: stay on OpenSandbox as-is.
3. **B2 = Presidio + NeMo (two tools) vs LLM Guard (one).** B2 bundles PII redaction (Presidio, 4.45)
   *and* injection defense (NeMo, 3.55). One-tool alternative: **LLM Guard (3.45)** does both — simpler,
   slightly lower, with a post-acquisition upkeep flag. LlamaFirewall (3.35) is the agent-tuned option.

## Gate flags carried into the stack

- **Langfuse, LiteLLM, Presidio, gVisor, garak, OpenCTI** — permissive/OSI licenses, no gate.
- **NeMo Guardrails** — Apache-2.0, but Colang is a custom DSL (mild lock-in).
- **Suricata** (GPLv2) and any **MISP** substitution (AGPL) — copyleft; fine internally, conscious call.
- Re-run **OpenSSF Scorecard + GitHub Insights** on this shortlist before adoption — Project Health and
  Security Posture scores are knowledge-based, not live.
