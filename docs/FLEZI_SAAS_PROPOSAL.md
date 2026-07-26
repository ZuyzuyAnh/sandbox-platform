# Flezi — AI Control Plane (SaaS Product)

> **"One gateway to govern all your AI agents."**

*Structured after `docs/reference/20260629_..._ENG.md` — the numbered Background → Overview →
Requirements → Delivery → Risk convention real enterprise buyers use to evaluate a proposal.*

---

## Executive Snapshot

| | |
|---|---|
| **Product** | Flezi — AI Control Plane (SaaS) |
| **What we sell** | Software. AI Gateway + Observability + Token Governance + Audit Trail in one platform. |
| **Core features** | Unified AI gateway (multi-model routing, cost control, fallback) · Agent identity & audit log (NHI, immutable trail) · Drift detection + agent trajectory monitoring · FinOps dashboard (cost per agent/team/use case) |
| **Sell to** | CTO + CISO (dual buyer — see §4) |
| **Global fit** | ✅✅ SaaS sells everywhere — no per-customer infrastructure, no regional deployment project |
| **Risk** | Competing directly with LangSmith, Portkey, Helicone — needs clear differentiation |
| **Differentiation** | Enterprise compliance (EU AI Act, SOC 2) baked in from day one — competitors build for developers; Flezi builds for enterprise governance |

---

## 1. Background and Purpose

Every prior piece of research in this workstream (`docs/archive/FLEZI_GOVERNANCE_COMBINED_RESEARCH.md`,
the OSS/AWS coverage matrices) proved full requirement coverage is *achievable* — but only by
**standing up and operating 6–10 separate systems**: a gateway (LiteLLM), a tracing store (Langfuse),
a threat-intel platform (OpenCTI), a policy engine, a sandbox runtime, a metering service (OpenMeter).
Each has its own deploy, upgrade, auth, and on-call burden — real infrastructure ownership before a
single agent request is ever observed.

**This proposal reframes the question.** Instead of "which tools should a customer assemble," Flezi
is the assembled, hosted, maintained answer — sold as one SaaS product, not a shopping list.

## 2. Proposal Overview

Flezi is a single control plane that every coding agent (Claude Code, Cursor, Copilot, custom agents)
points at via its API base URL. From that one integration point, Flezi provides:

1. Routing and governance of every model call (**Gateway**)
2. Full visibility into what agents did and how they're trending (**Observability**)
3. Cost control down to the individual agent (**FinOps**)
4. A defensible, immutable record of everything, tied to a real identity (**Audit**)

No infrastructure to provision, no OSS stack to patch, no AWS services to stitch together and
reconcile billing across. **One vendor, one integration, one bill.**

## 3. Core Features

### 3.1 Unified AI Gateway
*Multi-model routing, cost control, fallback.*
- Single API endpoint accepting multiple inbound dialects (Anthropic, OpenAI-compatible, Gemini) —
  any agent points at Flezi without changing its client code.
- Automatic fallback across providers on outage or rate-limit.
- Cost-aware routing — send traffic to the cheaper/faster model by policy, not just availability.
- **Reuse:** already partially live — `backend/routers/llmgw.py` (`proxy_messages`),
  `backend/services/llmgw_service.py`, `backend/models/llm_config.py` (`model_map`). Multi-dialect
  inbound is the main net-new build.

### 3.2 Agent Identity & Audit Log
*Non-human identity (NHI), immutable audit trail.*
- Every agent gets a scoped, revocable identity — not a shared API key copy-pasted into a laptop.
- Every request/response, tool call, and admin action captured as an **append-only, tamper-evident
  record** — the evidence a security review, audit, or incident post-mortem needs.
- **Reuse:** `backend/models/virtual_key.py` gives per-agent keys today; the hash-chained audit trail
  is net-new (previously scoped as `docs/archive/FLEZI_GOVERNANCE_IMPLEMENTATION.md` WS5).

### 3.3 Drift Detection & Agent Trajectory Monitoring
*Is the agent still behaving the way it did last week?*
- Full multi-step trajectory capture per session (tool calls, retries, outcomes), not just
  prompt/response pairs.
- Statistical drift detection on response quality, latency, and behavior — surfaced as an alert
  before it becomes an incident.
- **Reuse:** `backend/models/chat_message.py` is the capture substrate; trajectory reconstruction and
  drift scoring are net-new (this is what Langfuse/Phoenix/Evidently do individually in the earlier
  OSS research — Flezi absorbs the equivalent as one native feature).

### 3.4 FinOps Dashboard
*Cost per agent, per team, per use case.*
- Real-time token spend attribution at agent, team, and use-case granularity.
- Budgets and circuit breakers — auto-suspend an agent or key before it runs away.
- Show-back/charge-back exports for finance reconciliation.
- **Reuse:** `backend/models/token_usage.py`, `backend/models/virtual_key.py` (`token_limit`),
  `backend/services/usage_report.py` — the pillar closest to already built.

## 4. Target Customer — Sell to CTO + CISO

A dual-buyer motion, deliberately — this is also the crux of the differentiation claim in §6:

| Buyer | What they're buying | What they check before signing |
|---|---|---|
| **CTO / VP Eng** | Faster agent rollout, one integration instead of N tools, multi-provider flexibility (no lock-in to a single model vendor) | Does it slow agents down? Does it work with our existing stack? |
| **CISO / Security** | A defensible answer to "what are our AI agents doing and can we prove it" — identity, audit, compliance mapping | SOC 2 report, data handling, incident response, exportability of the audit log |

Most competitors sell to one buyer only (engineering). Selling to both means the deal survives a
security review instead of stalling in one — but it also means **both** buyers must be satisfied,
which is a heavier sales motion than a self-serve dev tool.

## 5. Market Fit — Global SaaS

| | DIY with OSS | Piecemeal AWS | **Flezi SaaS** |
|---|---|---|---|
| Infra to run | 6–10 self-hosted services | Fewer services, but still IAM/VPC/billing setup | **None** |
| Time to first agent connected | Weeks (deploy + wire together) | Days–weeks (AWS account setup, Bedrock gating) | **Minutes** (change a base URL) |
| Who's on-call for uptime | You | AWS (per-service SLA) | **Flezi** |
| Multi-provider (non-Bedrock) support | Yes, natively | Gated — most AWS eval/monitor tooling assumes Bedrock | **Yes** |
| Upgrades / new model support | You track & patch | AWS ships it | **Flezi ships it** |

**Why this sells everywhere:** unlike infra or on-prem software, there is no per-region deployment
project — a SaaS gateway is reachable from anywhere an agent can make an HTTPS call. The constraint
isn't geography, it's **data residency and compliance** (see §7) — which is a sales conversation, not
an engineering blocker.

## 6. Competitive Landscape & Differentiation

| | **Flezi** | LangSmith | Portkey | Helicone |
|---|---|---|---|---|
| Primary buyer | CTO **+ CISO** | Developer | Developer / platform eng | Developer |
| Multi-provider gateway | ✅ | ➖ (tracing-first, not a proxy) | ✅ | ✅ (proxy-based) |
| Tracing / observability | ✅ | ✅ (strength) | ◐ | ✅ |
| FinOps / cost dashboard | ✅ | ➖ | ◐ | ✅ (strength) |
| Agent identity (NHI) | ✅ | ➖ | ➖ | ➖ |
| Immutable audit trail | ✅ | ➖ | ➖ | ➖ |
| Compliance mapping (EU AI Act, SOC 2) | ✅ (proposed) | ➖ | ➖ | ➖ |
| Ecosystem coupling | Framework-agnostic | Tightest with LangChain/LangGraph | Framework-agnostic | Framework-agnostic |

**The gap these three share:** they are excellent **developer-experience** tools — fast self-serve
onboarding, great trace debugging (LangSmith especially), solid cost visibility (Helicone
especially), solid routing (Portkey especially). None of them lead with — or as far as we've found,
have — **identity, immutable audit, and compliance mapping as a first-class product surface.** That's
the gap Flezi's fourth pillar fills, and it's the reason this sells to a CISO, not just a CTO.

> **Caveat — verify before external use:** this comparison is built from earlier internal scoring
> (Portkey and Helicone are in `docs/archive/FLEZI_OSS_TOOL_SCORING.md`) plus general product
> knowledge of LangSmith; it is **not** a fresh competitive-intel pass. Compliance posture changes —
> confirm current SOC 2/certification status for each competitor before this claim goes in front of a
> customer. An inaccurate "they don't have SOC 2" claim is a credibility risk with exactly the CISO
> buyer this differentiation is aimed at.

## 7. Enterprise Compliance & Readiness

This is the differentiation made concrete, not just claimed:

- **EU AI Act** — obligations around logging, human oversight, and transparency for in-scope AI
  systems. Flezi's audit trail (§3.2) and gateway-level interception are the technical substrate that
  makes these obligations demonstrable, not just policy documents.
- **SOC 2** — the trust-service controls enterprise buyers require from *any* vendor before
  procurement (security, availability, confidentiality). This is table stakes for the CISO buyer in
  §4, independent of the AI-specific angle.
- **Control-to-standard traceability** — a living map from Flezi's actual controls (identity, audit,
  guardrails) to the standards a customer is audited against (EU AI Act, SOC 2, ISO/IEC 42001, NIST
  AI RMF), so "are you compliant" has an evidence-backed answer instead of a sales-deck bullet.
- **Data residency & portability** — the natural counter to the vendor-lock-in objection (see the
  Honda RFP tension in §8): open export of traces, audit logs, and cost data. The platform can be
  proprietary; the customer's data should never be trapped.

## 8. Why Now — External Validation

The Honda RFP researched in `docs/reference/HONDA_RFP_AIOPS_FINDINGS.md` independently confirms this
exact demand shape from a real enterprise buyer:
- An **AIOps maturity ladder (Lv.1–Lv.5)** ending in autonomous alert/incident handling — Flezi's
  drift + trajectory monitoring is a direct fit for the mid-tiers of that ladder.
- A named requirement to itemize **"token usage fees"** in vendor cost proposals — validates FinOps
  as a scored line item, not a nice-to-have.
- An explicit ask for **E2E dashboards spanning cost, reliability, and quality in one view** — the
  "one platform" pitch, not point tools.

**One honest tension:** the same RFP asks vendors to *"minimize dependence on Vendor and specific
tools so that new technologies and tools are always adopted."* A single-vendor SaaS is a harder sell
against that clause than a build-it-yourself OSS stack. The counter is §7's data-portability
commitment, not "trust us."

## 9. Scope Note — This Reopens a Decision Made Earlier

Two of these four pillars were previously scoped **out** of Flezi's active requirements:
- **Immutable audit trail** was explicitly deferred to a separate Governance team
  (`docs/archive/FLEZI_GOVERNANCE_REQUIREMENTS.md`, B5).
- The entire **Security & Identity** pillar (B1/B2/B6/B8, including agent identity) was dropped when
  scope narrowed to Observability+Governance (O/E/I/F), then narrowed again to Observability+FinOps.

Packaging both back in as "Agent Identity & Audit Log" is a legitimate product-strategy call — per §6
it's the actual differentiator — but it's worth a conscious decision, not silent scope creep: does
Flezi **own** identity/audit going forward, or is this built in partnership with whichever team owns
Governance/Compliance today?

## 10. Risks & Open Questions

- **Competitive risk (boss's flag):** LangSmith, Portkey, and Helicone are funded, live products with
  real usage. Differentiation must show up in the product on day one (identity + audit + compliance
  mapping), not just the pitch deck — otherwise this is a feature-parity fight Flezi enters late.
- **Compliance claims need verification** (§6) before any external pitch.
- **Pricing model** — per-agent/seat, per-token, or tiered by feature pillar? Not modeled here.
- **Audit trail ownership** (§9) needs a decision before this pillar is committed to a roadmap.
- **Drift detection accuracy** — statistical drift scoring needs a baseline period per customer;
  not zero-config on day one even if onboarding is.
- **Multi-tenancy & data residency** — a SaaS pitch invites a harder data-handling conversation than
  a self-hosted OSS stack; needs a dedicated security review before this goes external.

## 11. OSS Tool Coverage Research

To pressure-test §1's claim that going DIY means "standing up and operating 6–10 separate systems,"
this section scores 12 candidate OSS tools against 14 requirements derived directly from the four
core features in §3 (not the broader O/E/I/F framework used in earlier research) — Gateway (G1–G4),
Identity & Audit (ID1–ID3), Drift & Trajectory (DT1–DT3), FinOps (F1–F4).

![OSS coverage matrix](flezi_proposal_oss_coverage_matrix.png)

**No single OSS tool spans all four pillars** — the strongest single tools (LiteLLM, Portkey OSS) top
out at Gateway + partial FinOps; the strongest Drift/Trajectory tool (Arize Phoenix) touches nothing
else. That alone confirms §1's premise for *this exact* feature set, not just the broader platform.

**The sharpest finding: Identity & Audit is the pillar OSS serves worst, and it's the one Flezi is
proposing as the key differentiator (§6–7).**
- **SPIFFE/SPIRE** gives strong non-human identity (ID1: full) but **nothing** for the audit trail.
- **immudb** gives a strong immutable ledger (ID2: full) but **nothing** for identity.
- **No tool covers both** — meaning "Agent Identity & Audit Log" as *one* coherent feature isn't
  something to adopt off the shelf; it's a genuine integration Flezi has to build and own.
- **ID3 (admin action logging) has zero full coverage anywhere** in the matrix — pure custom build,
  same conclusion the earlier O/E/I/F research reached for its closest analog (immutable audit trail,
  archived B5).

**A reference "best-of-breed" OSS stack**, if someone tried to assemble this proposal's exact feature
set themselves, would need at minimum: **LiteLLM** (Gateway + FinOps) + **Arize Phoenix** (Drift &
Trajectory) + **SPIFFE/SPIRE + immudb** (Identity & Audit, two tools, still not fully unified) — four
to five systems, integrated by hand, with no shared concept of "this event belongs to this agent"
across the boundary between them. That gap *is* the product.

## 12. Appendix

- Reuse map and backend paths verified in this repo: §3, inline.
- External validation source: `docs/reference/HONDA_RFP_AIOPS_FINDINGS.md`.
- OSS coverage matrix source: `flezi_proposal_oss_coverage_matrix.png` (§11).
- Superseded research this proposal draws on: `docs/archive/` (OSS/AWS coverage matrices, tool
  scoring, prior requirements drafts).
