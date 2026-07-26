# Open Source Tool Scoring Rubric

Score each candidate tool 1–5 on each criterion below. Write down the concrete evidence you found (repo stats, docs, scorecard output) next to each score — this is what makes the score defensible later.

---

## 1. Functional Fit (suggested weight: 25)

| Score | Description |
|---|---|
| 1 | Missing multiple must-have requirements; would need major custom development to be usable |
| 2 | Covers basic use case but missing one or more important requirements; workarounds needed |
| 3 | Covers all must-have requirements adequately, some nice-to-haves missing |
| 4 | Covers all requirements well, plus some nice-to-haves, with clean extension points (API/plugins) for anything missing |
| 5 | Covers all requirements plus most nice-to-haves natively, purpose-built for your exact use case |

---

## 2. Project Health & Sustainability (suggested weight: 20)

| Score | Description |
|---|---|
| 1 | No commits in 12+ months; single maintainer inactive; issues/PRs go unanswered indefinitely |
| 2 | Sporadic commits (gaps of several months); slow issue response (weeks+); unclear if project is alive |
| 3 | Regular commits (monthly+); tagged releases exist but infrequent; single maintainer but responsive within days |
| 4 | Active commits (weekly+); regular tagged releases; small team (2-5) of maintainers; issue/PR turnaround in days |
| 5 | Foundation-backed (CNCF/Apache/LF) or well-funded company; multiple active maintainers; fast turnaround (<48h); clear governance docs and roadmap |

**Where to check:** GitHub Insights tab, commit history, release page, CONTRIBUTORS file, CHAOSS/Augur if available.

---

## 3. Security Posture (suggested weight: 20)

| Score | Description |
|---|---|
| 1 | Known unpatched CVEs; no security policy; no CI/testing visible; dependencies unpinned or outdated |
| 2 | Some CVE history with slow patch turnaround (months); minimal or no automated testing; no documented disclosure process |
| 3 | No known unpatched CVEs; basic CI tests on PRs; has a SECURITY.md but process is informal |
| 4 | Clean CVE history or fast patch turnaround (days-weeks); CI + some SAST/dependency scanning; clear vulnerability disclosure process |
| 5 | OpenSSF Scorecard score 7+/10 or CII Best Practices badge; branch protection, signed releases, fuzzing/SAST in CI, fast patch SLA |

**Where to check:** `scorecard --repo=<org>/<repo>` (OpenSSF), SECURITY.md, CVE databases (NVD/Snyk), Dependabot/Renovate config presence.

---

## 4. Documentation & Maintainability (suggested weight: 10)

| Score | Description |
|---|---|
| 1 | No docs beyond a sparse README; no examples; code has no tests |
| 2 | Basic README with install instructions only; sparse or outdated docs; minimal test coverage |
| 3 | Decent docs covering common use cases; some examples; reasonable test coverage; occasional gaps requiring source-diving |
| 4 | Comprehensive docs (install, config, API reference, examples); good test coverage; clear contribution guidelines |
| 5 | Excellent docs (tutorials, API reference, architecture docs, troubleshooting guide); high test coverage with CI gating merges; active community docs (wiki/forum) |

---

## 5. Operational Fit (suggested weight: 15)

| Score | Description |
|---|---|
| 1 | No packaged deployment option; manual build from source required; no observability hooks |
| 2 | Basic install package only; deployment requires significant manual configuration; no metrics/logging standard |
| 3 | Container image available; some deployment docs (Docker/basic K8s); basic logging, no standard metrics format |
| 4 | Container image + Helm chart or equivalent IaC; exposes Prometheus/OTel-compatible metrics; integrates reasonably with common stacks |
| 5 | First-class deployment tooling (Helm/Terraform/Operator); native OTel/Prometheus support; well-documented integration with major cloud platforms (Azure/AWS/K8s) |

---

## 6. Exit Risk / Lock-in (suggested weight: 10)

| Score | Description |
|---|---|
| 1 | Proprietary or unusual data formats; tightly coupled to one vendor's ecosystem; codebase too unhealthy to realistically fork |
| 2 | Semi-proprietary formats requiring custom export tooling; migration would require significant rework |
| 3 | Standard-ish data formats with some custom extensions; migration feasible but with moderate effort |
| 4 | Open standard formats (JSON/YAML/SQL); clear export/import tooling; codebase healthy enough to fork if needed |
| 5 | Fully open standards throughout; straightforward migration path documented; large enough community that a fork would be viable and likely to survive |

---

## Scoring sheet template

| Criterion | Weight | Tool A | Tool B | Tool C |
|---|---|---|---|---|
| Functional Fit | 25 | | | |
| Project Health | 20 | | | |
| Security Posture | 20 | | | |
| Documentation | 10 | | | |
| Operational Fit | 15 | | | |
| Exit Risk | 10 | | | |
| **Weighted Total** | | | | |

`weighted_total = Σ(score × weight) / 100` — max possible score is 5.0

**Gate first:** Before scoring, check each tool against your hard requirements (license compatibility, non-negotiable features, unpatched critical CVEs). Any failure here disqualifies the tool regardless of weighted score.