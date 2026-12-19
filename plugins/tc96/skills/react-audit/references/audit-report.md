---
description: "The template of the audit report: coverage, one block per tier, backlog and next actions."
---

# Audit report template

Fill every block. An empty tier is written "none", never deleted, so the reader can tell "checked and clean" from "not checked".

```markdown
# React performance audit — <app or package> — <date>

## Coverage
- Target: `<path>` · <n> source files · <n> components
- Probe families: react-bundle · react-best-practices · tanstack-review (or "skipped: no @tanstack/")
- Sampled: <k> of <n> IDs with hits, up to 3 occurrences each · Hotspots read in full: <files>
- Not covered: runtime behavior not measured, real bundle sizes without an analyzer run, rules of React, structure and forms

## Environment (tier 0)
| Item | State | Effect on this audit |
| --- | --- | --- |
| React version | 19.x | |
| React Compiler | on / off | on: manual-memo rows dropped |
| `<StrictMode>` | present / absent | |
| SSR or server code | yes / no | no: tier 3 skipped |
| Zustand | yes / no | |
| TanStack Query / Router | yes / no | yes: tier 4 reads the bridge |

## Tier 1 — Waterfalls (CRITICAL)
- `<ID>` — `src/x.tsx:12` — <what> · 3/3 sampled confirmed · systemic (4 files). Fix: <change>. Owner: `react-bundle`.

## Tier 2 — Bundle size (CRITICAL)
## Tier 3 — Server (HIGH)
## Tier 4 — Client data fetching (MEDIUM-HIGH)
## Tier 5 — Re-renders (MEDIUM)
- `<ID>` — `src/y.tsx:30` — <what> · 2/2 sampled confirmed · local · **suspected, unmeasured**: measure with <harness> before changing.

## Tier 6 — Rendering (MEDIUM)
## Tier 7 — JS micro-optimization (LOW-MEDIUM)

## Dropped as false positives
- <ID> in `src/list.tsx` — <why, one line>

## Suggestions (no rule)
- <observation without an ID, kept apart>

## Next three actions
1. <highest non-empty tier>
2. <next>
3. <next>
```

## Writing rules

- One item per **pattern**, not per occurrence; list extra files on the same line.
- Every item has an ID from `id-map.md`; without one it goes to "Suggestions (no rule)". Never invent an ID, never cite an alias.
- Counts are "hit lines" from the probe and "k/m sampled confirmed" from reading. A hit count is never the number of defects.
- Tiers 5 to 7: a measurement taken by the procedure in `react-performance-measurement.md`, or the words "suspected, unmeasured". Tiers 1 and 2 need no timing.
- Severity is the tier's and never changes.
- The owner is the skill that carries the fix, so the backlog can be handed out as is.
