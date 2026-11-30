---
name: react-best-practices
description: 'Applies top-level React performance practices, framework-free, when writing or reviewing React code, citing `REACT-BP-*` for new rules and the existing `REACT-*` IDs for the rest. Use for "make this render less", "is this a waterfall", "compound component with shared state", "should I use cache", "hoist this", "review this for performance practices", or before adding a listener, a default value, a conditional render or a store. Starts with five important practices, then composition, waterfalls, server, client data, re-render, rendering, gated JS and advanced rules, each with a Bridge to the stack skill that implements it. Not for measuring before optimizing (react-audit), folders and boundaries (frontend-arch), forms (react-form), writing Hooks (react-hook), component correctness (react-developer, react-review) or bundle splitting and Suspense boundaries for progressive streaming (react-bundle).'
source: "[React - Best Practices](../../docs/react/react-best-practices.md)"
docs:
  - /reactjs/react.dev
tags:
  - skill
  - react
  - performance
---

# react-best-practices

> **Source:** [React - Best Practices](../../docs/react/react-best-practices.md). This skill holds no rule text; what the note says wins. Rules that already have an ID live in their own note and are cited, never restated.
> **API surface:** Context7 `/reactjs/react.dev`. The rule and its ID come from the family's docs.

## Scope

| The question is… | Go to |
| --- | --- |
| a practice for writing or reviewing performant React | **this skill** |
| is it actually slow? measure first | `react-audit` (today [React - Performance Measurement](../../docs/react/react-performance-measurement.md)) |
| folders, boundaries, local barrels | `frontend-arch` (today `react-structure`) |
| a form | `react-form` (forms) |
| writing a custom Hook | `react-hook` (writing Hooks) |
| is this component correct? | `react-developer` · `react-review` |
| bundle size, code splitting, Suspense boundaries for progressive streaming | `react-bundle` |

No Next.js, no RSC framework, no SSR framework APIs here.

## Load

```
ALWAYS                  note § 1 (gates) · § 2 (important practices) · references/id-map.md
COMPOSING               note § 3 + references/composition.md
SAYING "USE cache"      note § 4 (three pieces of evidence; Server Components only)
ASYNC OR REQUEST CODE   note § 5, § 6
LISTENERS, STORAGE      note § 7
RENDER COST             note § 8, § 9
JS MICRO-OPTIMIZATION   note § 10 (hot path or evidence only)
A RULE CLASHES WITH THE STACK   references/conflicts.md, then references/bridges.md
NEVER                   restate a rule that has an ID elsewhere
```

References: `id-map.md` (ID to note and section, generated), `conflicts.md`, `composition.md`, `bridges.md` (rule to stack skill).

## Routing by task

| Task | Steps |
| --- | --- |
| write a component | 1 → 2 |
| review a diff for these practices | 1 → 3 → 4 |
| compound component with shared state | 2 (composition) |
| state needed by components in different places on screen | 2 (provider, `REACT-BP-34`) |
| decide whether to cache or memoize | 2 (gates) |

## Step 1 — Probe

```bash
bash "${CLAUDE_SKILL_DIR}/scripts/probes.sh" <target>
```

Pass the narrowest target the diff allows. A probe points; it is **not a finding**. A finding needs the passage read and a `file:line`. Probes only cover the shapes grep can see.

Before anything that memoizes: check whether the React Compiler is active (`REACT-PERF-02`). Under an active Compiler, "hoist this JSX" is not a finding.

## Step 2 — Write with the practices

1. Start with the five important practices (note § 2): derive in render (`REACT-PAT-01`), derived booleans (`REACT-BP-01`), hoisted JSX (`REACT-BP-02`), hoisted defaults (`REACT-BP-03`), condition on the element (`REACT-BP-04`).
2. Shared state across parts: read `package.json`. No Zustand means Context; Zustand present means one store per instance (`REACT-BP-05`). State used by components that are not nested in one another moves into a dedicated provider at their closest common ancestor; consumers only need to be inside its boundary (`REACT-BP-34`). Details in `${CLAUDE_SKILL_DIR}/references/composition.md`.
3. Before `cache`: three pieces of evidence (`REACT-BP-06`), and it is for Server Components only per react.dev. In a client app the answer is `useMemo` under `REACT-PERF-01`, or `tanstack-query` for remote data.
4. Async: start independent work together, start early and await late (`REACT-BP-07..09`).
5. JS rules in note § 10 are gated: apply only on a hot path or with evidence.
6. Every rule's Bridge names the stack skill to load next; the list is in `${CLAUDE_SKILL_DIR}/references/bridges.md`.

## Step 3 — Review

Order of attack comes from [React - Performance and Concurrency](../../docs/react/react-performance-and-concurrency.md) § 1: state placement and composition before anything in § 10. A gated rule on cold code is not a finding. When another skill already owns the rule (conflicts table), cite it and stop.

## Step 4 — Report

```
`RULE-ID` — file:line
<what is wrong, one sentence>
Fix: <concrete change>
See React - Best Practices § <section>.
```

An ID exists elsewhere: cite the canonical one, never a `REACT-BP-*` copy. Never cite an alias from [React.js](../../docs/react/react-js.md) § 6.2. No ID: "Suggestions (no rule)". **Never invent a `REACT-BP-*`.** Declare what was not verified; silence reads as approval.

After editing the note, run:

```bash
bash "${CLAUDE_SKILL_DIR}/scripts/generate-id-map.sh"
bash "${CLAUDE_SKILL_DIR}/scripts/check-consistency.sh"
```

## Neighbors

| Layer | Skill |
| --- | --- |
| remote data, cache, `select`, parallel queries | `tanstack-query` |
| routes, loaders, search params | `tanstack-router` |
| API handlers, per-request state | `elysia-build` |
| lists with per-item data, N+1 | `drizzle-query` |
| runtime, module-level setup | `bun-runtime` |
| component interior · structure | `react-review` · `react-structure` |
| bundle splitting · Suspense boundaries for progressive streaming | `react-bundle` |
