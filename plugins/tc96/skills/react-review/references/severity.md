---
description: The fixed severity levels, their verdict effect and why the review never reclassifies.
---

# Severity — fixed, never reclassified by the review

The review does not decide severity. It looks it up: `id-map.md` has one row per ID, built from the notes. A finding keeps the level the rule has, whatever the reviewer thinks of the code.

## The levels

| Level | What | Verdict effect |
| --- | --- | --- |
| blocking | breaks React's contract: `REACT-PURE-*`, `REACT-HOOK-*`, `REACT-CALL-*`; plus every rule whose note says `blocking` (waterfalls and bundle) | block |
| high | latent bug: the critical rules of [React.js](../../../docs/react/react-js.md) § 6.1 (`REACT-EFFECT-06`, `REACT-PAT-03`, `REACT-ASYNC-08`, `REACT-RSC-06`, `REACT-DOM-01`…) and every rule whose note says `high` | request changes |
| medium | every rule whose note says `medium`, and the other `REACT-*`, `RHF-*`, `TSQ-*`, `TSR-*` | request changes when systemic (confirmed in 2+ files), otherwise a comment |
| low | rules whose note says `low` (gated JS); without a measurement they are reported as "suspected, unmeasured" | comment |
| no rule | preference | not a finding; separate "Suggestions (no rule)" section |

## Where the level comes from

Order of sources, first match wins:

1. The rule's own `Severity` column in the note that declares it. Every table that declares rule IDs now has this column; it is the source.
2. The table above, only as a fallback for a declared ID whose row has no column.

`id-map.md` is the result of applying this order to every declared ID.

The notes use one word the table above does not: `critical` (the `REACT-ARCH-*` rules of [React feature folder](../../../docs/react/react-feature-folder.md) § 4). The map reads `critical` as `high`, the same level that [React.js](../../../docs/react/react-js.md) § 6.1 gives to the critical rules.

Decision: `REACT-PERF-01` and `REACT-RSC-03` are listed in § 6.1 but are `medium`. In a UI kit, `'use client'` at the leaves and unmeasured memoization are not latent bugs. `TSQ-SSR-04` (a `QueryClient` per request; a shared cache leaks data between users) is `high`.

## Rules of use

- A level that is not in the map is not invented: the ID is undeclared, so the finding is invalid.
- A probe hit has no level until the passage is read and becomes a finding.
- A `low` rule with no measurement is written "suspected, unmeasured" and never raises the verdict.
- `systemic` means the same medium rule is confirmed by reading in two or more files of the scope. One file stays a comment.
- A finding that contradicts a decision in a precedence or conflicts table is dropped, not downgraded (`report-format.md`).

## Related

- `report-format.md` — the finding and the verdict line
- `id-map.md` — the lookup
