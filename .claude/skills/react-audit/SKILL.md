---
name: react-audit
description: 'Audits the performance of a whole React app by impact tier, top tier first (waterfalls, bundle size, server, client data fetching, re-renders, rendering, JS micro-optimization), not one change. Runs the probes of react-bundle, react-best-practices and, when TanStack is present, tanstack-review once, reads the environment first (React Compiler, StrictMode, SSR), confirms each hit by sampling, requires a measurement before any slowness claim in tiers 5 to 7 (otherwise "suspected, unmeasured"), and returns a backlog ordered by impact, citing existing `REACT-*`, `REACT-BP-*`, `REACT-BUNDLE-*` and `TSQ-*` IDs. Use for "audit our React performance", "why is this app slow", "what do we optimize first", "where are the waterfalls", "is the bundle the problem", or before a performance sprint. Not for a PR or diff (react-review, react-structure), writing code (react-best-practices, react-bundle), or the health of rules of React, structure and forms: this skill used to cover that and no longer does.'
source: "[React - Best Practices](../../docs/react/react-best-practices.md)"
docs:
  - /reactjs/react.dev
tags:
  - skill
  - react
  - audit
  - performance
---

# react-audit

> **Source:** the rule text lives in [React - Best Practices](../../docs/react/react-best-practices.md), [React - Bundle Size and Progressive Rendering](../../docs/react/react-bundle.md) and [React - Performance Measurement](../../docs/react/react-performance-measurement.md). This skill orders, samples and reports; it never restates or creates a rule.
> **API surface:** Context7 `/reactjs/react.dev`.

## Scope

An audit answers **"where does this app lose the most time, and what do we fix first?"** The unit is a **pattern** across files, the method is **sampling**, the output is a **backlog ordered by impact**, not a block/approve verdict.

| The question is… | Go to |
| --- | --- |
| is this PR or diff correct? | `react-structure` then `react-review` |
| writing a performance-aware component | `react-best-practices` |
| splitting a bundle, placing a Suspense boundary | `react-bundle` |
| rules of React, structure, forms health | not covered here anymore (older versions of this skill did; the git history keeps it) |
| a TanStack Query or Router verdict | `tanstack-review` |

## Load

```
ALWAYS      references/tiers.md · react-performance-measurement.md (REACT-PERF-11..19) before any tier 5-7 claim
CONFLICTS   ../react-best-practices/references/conflicts.md · ../react-bundle/references/precedence.md (TanStack and Drizzle win where listed)
TO CITE     references/id-map.md
NEVER       the rule notes up front; open one only to confirm a sampled finding
```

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

One item per pattern, in tier order. Each: ID, `k/m`, systemic or local, one `file:line`, the concrete fix, the owning skill (`react-best-practices`, `react-bundle`, `tanstack-query`, `tanstack-router`, `drizzle-query`) and the measurement status for tiers 5 to 7. Fill `references/audit-report.md`. State coverage (target, files, probe families that ran or were skipped, rows sampled, hotspots read) and recommend at most **three** next actions, the first from the highest non-empty tier.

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

## Neighbors

| Layer | Skill |
| --- | --- |
| fixing: waterfalls, server, client data, re-renders, rendering, JS | `react-best-practices` |
| fixing: bundle size and Suspense boundaries | `react-bundle` |
| remote data and cache · routing | `tanstack-query` · `tanstack-router` (they win collisions) |
| per-row database reads | `drizzle-query` |
| TanStack verdict | `tanstack-review` |
| diff or PR | `react-review` · `react-structure` |
