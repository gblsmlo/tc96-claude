---
name: react-bundle
description: 'Applies framework-free React rules for bundle size (download only what is needed, when it is needed) and for Suspense boundaries that render progressively (never block the page on an `await` at the root), citing `REACT-BUNDLE-*` for new rules and the existing `REACT-ASYNC-*` and `REACT-DOM-*` IDs for the rest. Use for "the page waits for everything", "where do the Suspense boundaries go", "lazy load this", "import this only on click", "defer analytics", "this chunk is huge", "preload on hover", or before adding a heavy dependency. Ends each rule with a Bridge to `tanstack-router` and `tanstack-query`, which win on any collision. Not for re-renders and Promise.all placement (react-best-practices), measuring first (react-audit), local barrels and folders (react-structure), or route code splitting mechanics (tanstack-router).'
source: "[React - Bundle Size and Progressive Rendering](../../docs/react/react-bundle.md)"
docs:
  - /reactjs/react.dev
tags:
  - skill
  - react
  - bundle
  - suspense
---

# react-bundle

> **Source:** [React - Bundle Size and Progressive Rendering](../../docs/react/react-bundle.md). This skill holds no rule text; what the note says wins.
> **API surface:** Context7 `/reactjs/react.dev`. The rule and its ID come from the family's docs.

## Scope

| The question is… | Go to |
| --- | --- |
| what blocks the first paint, where a boundary goes, what to download and when | **this skill** |
| re-renders, `Promise.all` and `await` placement inside a function, other performance | `react-best-practices` |
| route code splitting, `loader`, preload of links | `tanstack-router` |
| prefetch, `useSuspenseQuery`, query errors | `tanstack-query` |
| is the bundle really the problem? measure first | `react-audit` |
| local barrels, folders, who imports whom | `frontend-arch` (today `react-structure`) |

Bundle size is optimized after it is measured. If nobody has measured, say so before changing code.

## Load

```
ALWAYS                  note § 1 (two questions) · § 4 (precedence over TanStack)
PROGRESSIVE RENDERING   note § 2 (REACT-BUNDLE-01..03) + REACT-ASYNC-01, -02, -06, -08, -10
BUNDLE                  note § 3 (REACT-BUNDLE-04..09) + REACT-ASYNC-04, -05, REACT-DOM-07
SSR PROJECT ONLY        REACT-DOM-04, REACT-DOM-05
BEFORE CITING AN ID     references/id-map.md
ON A COLLISION          references/precedence.md, then the TanStack skill
NEVER                   restate a TanStack rule; cite a framework API; add a rule here instead of in the note
```

References: `id-map.md` (generated: ID → where declared), `precedence.md` (what wins over what), `bridges.md` (rule → TanStack skill and ID).

## Routing by task

| Task | Steps |
| --- | --- |
| a page waits for all its data | 1 → 2 |
| choose where boundaries go | 2 |
| a chunk is too big, or a dependency is heavy | 1 → 3 |
| write new code | 3 → 4 |
| review a diff | 1 → 4 |

## Step 1 — Probe

```bash
bash "${CLAUDE_SKILL_DIR}/scripts/probes.sh" <target>
```

`<target>` is the changed directory, or `src`. Each hit prints `file:line` and the ID. A probe points; it is not a finding. Read the passage first. Probes are heuristics: the `lazy` without `Suspense` probe looks at one file only.

## Step 2 — Progressive rendering

1. Find every `await` that runs before the first `return` of a page: `REACT-BUNDLE-01`.
2. Split the data into critical and secondary: `REACT-BUNDLE-03`. Critical blocks; secondary starts without `await` and is read in its own boundary.
3. One slow source per boundary: `REACT-BUNDLE-02`, with the boundary rules of `REACT-ASYNC-01`, `-02`, `-08`.
4. In a routed app, read `references/precedence.md` before touching a `loader`.

## Step 3 — Bundle

`REACT-BUNDLE-04` heavy component → `lazy`; `-05` single-action module → `import()` in the handler; `-06` third-party script → after the first paint; `-07` static import paths; `-08` preload on intent; `-09` subpath of a heavy third-party package. Local feature barrels are out of scope (`REACT-ARCH-02`).

## Step 4 — Report

```
`RULE-ID` — file:line
<what is wrong, one sentence>
Fix: <concrete change>
See React - Bundle Size and Progressive Rendering § <section>.
```

An ID declared in the note is a finding. Anything else is "Suggestions (no rule)". Never invent a `REACT-BUNDLE-*`. A rule whose Bridge points to a TanStack skill is reported with that skill named as the owner of the fix. After editing the skill or the note:

```bash
bash "${CLAUDE_SKILL_DIR}/scripts/check-consistency.sh"
```

## Neighbors

| Layer | Skill |
| --- | --- |
| other performance practices | `react-best-practices` |
| routing and loaders · queries | `tanstack-router` · `tanstack-query` |
| measurement | `react-audit` |
| local barrels and layers | `frontend-arch` (today `react-structure`) |
