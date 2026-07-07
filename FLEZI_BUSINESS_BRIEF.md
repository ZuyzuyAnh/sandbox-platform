# Flezi Sandbox – Business Brief

## Key Features

- **Isolation by design** — Per-sandbox containers with enforced OS kernel boundaries; compromised or tricked agent code cannot reach host systems, other sessions, or production infrastructure
- **Centralized control** — Admin dashboard with real-time session visibility, resource monitoring, and org-wide policy enforcement — replaces scattered processes across developer machines
- **Cost and usage governance** — Per-user token budgets and spending caps enforced at the gateway; full request/response audit log for attribution, compliance, and cost accountability
- **Infra-agnostic deployment** — Run on cloud VMs (AWS EC2, GCP, Azure), on-prem servers, or Kubernetes without re-architecture
- **Tech-stack blueprints** — Prebuilt sandbox images with project-specific toolchains pre-installed; developers start coding, not configuring environments

---

## Problems & Solution

| Problem | Flezi Feature |
|---------|---------------|
| **Agent code runs with host-level access**: AI agents on developer machines or shared CI operate with the same permissions as the user — ~/.aws, .env, SSH keys, internal networks. A tricked or compromised agent is an insider threat. | **Isolation by design** — Agents run in disposable containers with an empty environment. No prod credentials, no host access, no lateral movement path. |
| **No hard perimeter around AI actions**: Prompt injection and tool-use loops can override software guardrails. Once an agent executes code on the host, policies become suggestions — there's nothing stopping data exfiltration or infrastructure damage. | **Isolation by design** — Network policies enforced at the container level, not the application layer. Physics stops what policies can't. |
| **AI spending is invisible until the invoice**: Token usage is scattered across personal API keys and developer machines. No central view of who's spending what, no per-team budgets, no early warning before costs spike. | **Cost and usage governance** — Per-user token limits and spending caps enforced at the gateway. Usage attributed per session, per user, per team — in real time. |
| **Network access is all-or-nothing**: Agents either get full network access (security risk) or are fully air-gapped (unusable). No per-project or per-team network policy without custom engineering per environment. | **Isolation by design** — Container-level network isolation configured per sandbox, team, or project from the admin dashboard. Fine-grained without touching individual machines. |

---

## Comparison: Flezi vs. Competitors

| Dimension | CodeSandbox | StackBlitz | Replit | Flezi Sandbox |
|-----------|-------------|-----------|--------|---------------|
| AI capability | Code suggestions / chat assistant | Code suggestions / chat assistant | Code suggestions / chat assistant | Agentic AI that builds and ships code end-to-end |
| Data & Cost control | Vendor controls AI, pricing, data | Vendor controls AI, pricing, data | Vendor controls AI, pricing, data | Set budgets, own data, choose model |
| Isolation | Yes (varies by plan) | Browser only | Yes (varies by plan) | Yes — by default |
| Network access control | No | No | No | Yes |
| Deployment | SaaS | SaaS | SaaS | On-prem / Cloud |

---

## Business Value

Flezi's value is **not** "cheaper compute." Browser-based, disposable container dev environments are commodity — GitHub Codespaces, Coder, and Gitpod all offer them. On raw infrastructure, Flezi is competitive with those platforms and cheaper than VDI, but that is a tailwind, not a moat. The defensible value is the **AI-governance and audit layer** wrapped around disposable isolation, self-hosted in your own boundary.

### Cost: competitive, not the headline

**Scenario: 20 developers, agentic AI 6–8 h/day, 2 vCPU / 8 GB per sandbox → ~40 vCPU / 160 GB peak.** AWS us-east-1, July 2026.

| Metric | VDI (AWS WorkSpaces) | Container platform (Codespaces / Coder) | Flezi Sandbox |
|--------|----------------------|------------------------------------------|---------------|
| **Compute model** | 4 vCPU / 16 GB always-on per user | Bin-packed sessions on shared nodes | Bin-packed sessions on shared EC2 node pool |
| **Monthly infra** (20 devs) | Power bundle ~$78/user → **~$1,560/mo** | Shared nodes → **~$900–1,200/mo** | EC2 node pool (see note) → **~$800–1,200/mo** |
| **Idle cost** | Pays for desktops 24/7 | Packs onto shared nodes | Packs onto shared nodes |
| **Onboarding** (per hire) | 2h IT + 1h dev = ~$350 | Minutes = ~$0 | Self-service, minutes = ~$0 |

> **Node-pool note:** OpenSandbox requires privileged/nested-container nodes, so Flezi runs on an **EC2 node pool, not Fargate** — there is no per-second "zero-idle" billing. The compute saving vs. VDI comes from **bin-packing + CPU overcommit** (20 sandboxes served on ~24–40 vCPU instead of 80 dedicated vCPU), not from serverless pricing. Against container platforms, Flezi is **at cost parity** — they use the same economics.

**Takeaway:** ~2× cheaper than VDI, roughly on par with Codespaces/Coder. Cost alone does not justify Flezi over a container dev platform.

### The real differentiator: AI governance & auditability

This is what VDI *and* generic container dev platforms do **not** give you out of the box.

| Capability | VDI / WorkSpaces | Codespaces / Coder | Flezi Sandbox |
|------------|------------------|--------------------|---------------|
| **Per-user AI token budget & hard spend cap** | No | No | **Yes — enforced at the gateway** |
| **AI spend attribution** (user / team / session) | No | No | **Yes — real-time** |
| **Agent-action audit trail** (every tool call & command the agent ran) | No | No — records *your* code, not the agent's actions | **Yes — full session transcript** |
| **Egress control scoped to untrusted agent code** | VPC-level only | Limited | **Yes — per-sandbox network policy** |
| **Disposable isolation for untrusted agent code** | Partial | Yes | **Yes — by default, empty environment** |
| **Self-hosted, data stays in your boundary** | On-prem only | Coder: yes / Codespaces: no | **Yes** |

### What this is worth

- **The governance layer is what makes agentic AI approvable by security & compliance.** Without per-user cost caps and an agent-action audit trail, an org either blocks agents (lost velocity) or accepts unlogged, uncapped risk. That is the decision Flezi changes.
- **Buy-vs-build vs. container platforms:** Codespaces/Coder match Flezi on compute but leave you to build AI cost-control and agent auditability yourself. Flezi ships them integrated.
- **Cost gap vs. VDI** (~2×, and no idle desktops) is a supporting argument — real, but not the reason to buy.

*Sources: [AWS WorkSpaces pricing](https://aws.amazon.com/workspaces/pricing/) (Power bundle 4 vCPU/16 GB, ~$78/user/mo AlwaysOn), [AWS EC2 on-demand pricing](https://aws.amazon.com/ec2/pricing/on-demand/), AWS us-east-1, July 2026.*

---

## Demo Scenarios

### Developer Viewpoint
- Clicks "Start Sandbox" → VS Code in browser, ready in seconds
- Runs Claude Code agent inside container — builds features, edits files, runs tests end-to-end
- Agent operates at full speed with no approval gates; isolation means no risk to prod infrastructure
- Session auto-deletes on TTL; next session starts fresh

### Admin Viewpoint
- Single dashboard: active sessions, CPU/memory per sandbox, TTL countdown, activity log
- Sets token budgets per user or team; gets alerted before spending spikes
- Configures network policies per project from one place — no per-machine engineering
- One click to terminate a session; full audit trail available for compliance or incident review
