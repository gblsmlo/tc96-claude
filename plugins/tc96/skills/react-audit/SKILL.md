---
name: react-audit
description: Audits the performance of a whole React app by impact tier, sampling hits and requiring a measurement for tiers 5 to 7; returns a backlog by impact. Not for a diff (react-review, react-structure) or writing code (react-best-practices).
docs:
  - /reactjs/react.dev
  - ../../docs/react/react-best-practices.md
  - ../../docs/react/react-bundle.md
  - ../../docs/react/react-performance-measurement.md
tags:
  - skill
  - react
  - audit
  - performance
rules:
  - REACT-ASYNC
  - REACT-BP
  - REACT-BUNDLE
  - REACT-DOM
  - REACT-EFFECT
  - REACT-FORM
  - REACT-PAT
  - REACT-PERF
  - REACT-PURE
  - REACT-RSC
  - REACT-STATE
  - REACT-UTIL
  - TSQ-SSR
---

# react-audit

Answer "where does this app lose the most time, and what do we fix first?" for a whole React app. The unit is a pattern across files, the method is sampling, and the output is a backlog ordered by impact, not a block or approve verdict. The skill orders, samples and reports; it never restates or creates a rule. It runs the probes of `react-bundle`, `react-best-practices` and, when TanStack is present, `tanstack-review` once, reads the environment first, and cites the existing `REACT-*`, `REACT-BP-*`, `REACT-BUNDLE-*` and `TSQ-*` IDs.

## References

| File | Holds | Read at |
| --- | --- | --- |
| [tiers.md](references/tiers.md) | the fixed tier order, severity, IDs and probe coverage per tier | step 3 |
| [../../docs/react/react-performance-measurement.md](../../docs/react/react-performance-measurement.md) | `REACT-PERF-11..19`, the measurement procedure | step 4, before any tier 5-7 claim |
| [false-positives.md](references/false-positives.md) | probe hits that fire outside their scope | step 3 |
| [audit-report.md](references/audit-report.md) | the report template | step 5 |
| [id-map.md](references/id-map.md) | ID to note and section; required before citing | step 5 |
| `../react-best-practices/references/conflicts.md`, `../react-bundle/references/precedence.md` | which skill wins a collision (TanStack and Drizzle win where listed) | step 3, on a collision |
| `scripts/audit.sh` | the probe run of step 1; options in step 1 | step 1 |
| project `docs/foundations/` and `docs/stack/` | the rules in force for the prefixes in `rules:`; the plugin note is the fallback | before the first step |

Open the rule notes only to confirm a sampled finding, never up front.

## When this skill stops or hands over

| Case | Do |
| --- | --- |
| Is this PR or diff correct? | `react-structure`, then `react-review`. |
| Writing a performance-aware component | `react-best-practices`. |
| Splitting a bundle, placing a Suspense boundary | `react-bundle`. |
| The health of rules of React, structure or forms | Not covered; say so. |
| A TanStack Query or Router verdict | `tanstack-review`. |
| The project's doc for a prefix in `rules:` has another major version, or lists the rule in `local-changes` | Follow the project and report the difference. |

## Steps

### 1. Run the probes once

```bash
bash "${CLAUDE_SKILL_DIR}/scripts/audit.sh" <target> <out-dir>
```

`<target>` is the app's source root (`src`, or `apps/<name>/src`; one run per app). `<out-dir>` defaults to `.react-audit`; keep it out of version control. The script prints the inventory, the environment, hits grouped by tier in the fixed order with the top file per ID, and hotspots. A sibling probe script that is missing prints `skipped: <name> not found`. A hit is a lead, never a finding.

### 2. Read the environment (tier 0)

- **React Compiler active** → drop the manual-memo rows (`REACT-PERF-02`); the script already removes them.
- **No `<StrictMode>`** → impure render goes unnoticed in development.
- **No SSR or server code in scope** → tier 3 is skipped with one line.
- **Zustand present** → store rows (`REACT-BP-05`, `REACT-STATE-*`) are read against it; a store never holds remote data (`REACT-PAT-03`).
- **TanStack Query or Router present** → tier 4 also reads the `tanstack-review` probes, and its rules win collisions per the conflict tables.

### 3. Confirm by sampling, top tier first

Go tier 1 to 7 in order; do not reorder by taste. For each ID with hits read up to **three** occurrences, the top file first, then other files. Record `k/m sampled confirmed`.

- 0 confirmed is a probe false positive: drop it in one line (`references/false-positives.md`).
- **Systemic** = confirmed in 2 or more files: fixed by a rule or one refactor. **Local** = one file.
- A probe cannot see everything: `references/tiers.md` lists, per tier, what must be read by hand. Read the hotspot files for it.
- Never report a hit count as a finding. Report "`n` hit lines, `k/m` sampled confirmed". Never invent an ID: no ID in `references/id-map.md` means the observation goes to "Suggestions (no rule)".

### 4. Measure where the tier needs it

- **Tiers 1 and 2 are structural**: a waterfall or a heavy eager import is a finding by reading. No timing needed.
- **Tiers 5 to 7 claim slowness.** A finding needs a measurement taken by the procedure in [React - Performance Measurement](../../docs/react/react-performance-measurement.md) (`REACT-PERF-11`, `REACT-PERF-12`, `REACT-PERF-13`); otherwise it is reported as **suspected, unmeasured** with the measurement to take. Timing never decides alone (`REACT-PERF-11`).
- **Tiers 3 and 4**: structural when the rule is a placement or a duplicate request; a claim of "slow" still needs a measurement.
- Tier 7 only on a hot path or with evidence (the gate in the note).

### 5. Backlog

One item per pattern, in tier order. Each: ID, `k/m`, systemic or local, one `file:line`, the concrete fix, the owning skill (`react-best-practices`, `react-bundle`, `tanstack-query`, `tanstack-router`; a database read has no skill: `DRZ-QUERY`) and the measurement status for tiers 5 to 7. Fill `references/audit-report.md`. State coverage (target, files, probe families that ran or were skipped, rows sampled, hotspots read) and recommend at most **three** next actions, the first from the highest non-empty tier.

## Report format

One block per tier, in this order; an empty tier is written "none", never deleted.

| Tier | Severity (fixed) |
| --- | --- |
| 1 Waterfalls · 2 Bundle size | CRITICAL |
| 3 Server | HIGH |
| 4 Client data fetching | MEDIUM-HIGH |
| 5 Re-renders · 6 Rendering | MEDIUM |
| 7 JS micro-optimization | LOW-MEDIUM |

Finding line: `` `ID` — file:line `` — what · `k/m sampled confirmed` · systemic or local · (tiers 5-7) measured with `<command>` or **suspected, unmeasured**.

Severity is the tier's; a finding never changes it.

## Related skills

| Layer | Skill |
| --- | --- |
| fixing: waterfalls, server, client data, re-renders, rendering, JS | `react-best-practices` |
| fixing: bundle size and Suspense boundaries | `react-bundle` |
| remote data and cache · routing | `tanstack-query` · `tanstack-router` (they win collisions) |
| per-row database reads | no skill (`DRZ-QUERY`) |
| TanStack verdict | `tanstack-review` |
| diff or PR | `react-review` · `react-structure` |
