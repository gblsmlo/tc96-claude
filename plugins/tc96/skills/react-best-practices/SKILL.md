---
name: react-best-practices
description: Applies framework-free React performance practices when writing or reviewing code, citing REACT-BP-* and the existing REACT-* IDs. Not for measuring first (react-audit), bundles (react-bundle), Hooks (react-hook) or forms (react-form).
docs:
  - /reactjs/react.dev
  - ../../docs/react/react-best-practices.md
  - ../../docs/react/react-performance-and-concurrency.md
  - ../../docs/react/react-performance-measurement.md
  - ../../docs/react/react-js.md
tags:
  - skill
  - react
  - performance
rules:
  - REACT-ARCH
  - REACT-ASYNC
  - REACT-BP
  - REACT-DOM
  - REACT-EFFECT
  - REACT-FORM
  - REACT-HK
  - REACT-PAT
  - REACT-PERF
  - REACT-PURE
  - REACT-REF
  - REACT-RSC
  - REACT-STATE
  - REACT-UTIL
  - TSQ-SSR
---

# react-best-practices

Write or review React code with the top-level performance practices: five important practices first, then composition, waterfalls, server, client data, re-render, rendering, gated JS and advanced rules. Each rule ends with a Bridge to the stack skill that implements it. The skill holds no rule text: the note wins, and a rule that already has an ID elsewhere is cited, never restated. No Next.js, RSC framework or SSR framework API appears here.

## References

| File | Holds | Read at |
| --- | --- | --- |
| [React - Best Practices](../../docs/react/react-best-practices.md) § 1, § 2 | the gates and the five important practices | step 2, always |
| [React - Best Practices](../../docs/react/react-best-practices.md) § 3, [composition.md](references/composition.md) | composition: providers, compound state, slots | step 2, when composing |
| [React - Best Practices](../../docs/react/react-best-practices.md) § 4 | `cache`: three pieces of evidence, Server Components only | step 2, on "use cache" |
| [React - Best Practices](../../docs/react/react-best-practices.md) §§ 5-7 | waterfalls, server, client data, listeners, storage | step 2, for async, request or listener code |
| [React - Best Practices](../../docs/react/react-best-practices.md) §§ 8-10 | render cost; JS micro-optimization (hot path or evidence only) | step 2, for render cost |
| [id-map.md](references/id-map.md) | ID to note and section, generated | step 4, before citing |
| [conflicts.md](references/conflicts.md) | which skill wins when a rule clashes with the stack | step 3, on a clash |
| [bridges.md](references/bridges.md) | rule to stack skill | step 2, to pick the skill to load next |
| `scripts/probes.sh` | the probes of step 1 | step 1 |
| `scripts/generate-id-map.sh`, `scripts/check-consistency.sh` | regenerate the map and check IDs after editing the note | after editing the note |
| project `docs/foundations/` and `docs/stack/` | the rules in force for the prefixes in `rules:`; the plugin note is the fallback | before the first step |

## When this skill stops or hands over

| Case | Do |
| --- | --- |
| Is it actually slow? Measure first | `react-audit` (the procedure is in [React - Performance Measurement](../../docs/react/react-performance-measurement.md)). |
| Folders, boundaries, local barrels | `react-structure`. |
| A form | `react-form`. |
| Writing a custom Hook | `react-hook`. |
| Is this component correct? | `react-developer`, `react-review`. |
| Bundle size, code splitting, Suspense boundaries for progressive streaming | `react-bundle`. |
| The project's doc for a prefix in `rules:` has another major version, or lists the rule in `local-changes` | Follow the project and report the difference. |

## Steps

| Task | Run |
| --- | --- |
| write a component | steps 1, 2 |
| review a diff for these practices | steps 1, 3, 4 |
| compound component with shared state, or state used in different places on screen | step 2, point 2 |
| decide whether to cache or memoize | step 2, points 1 and 3 |

### 1. Probe

```bash
bash "${CLAUDE_SKILL_DIR}/scripts/probes.sh" <target>
```

Pass the narrowest target the diff allows. A probe points; it is not a finding: a finding needs the passage read and a `file:line`. Probes only cover the shapes grep can see.

Before anything that memoizes, check whether the React Compiler is active (`REACT-PERF-02`). Under an active Compiler, "hoist this JSX" is not a finding.

### 2. Write with the practices

1. Start with the five important practices (note § 2): derive in render (`REACT-PAT-01`), derived booleans (`REACT-BP-01`), hoisted JSX (`REACT-BP-02`), hoisted defaults (`REACT-BP-03`), condition on the element (`REACT-BP-04`).
2. Shared state across parts: read `package.json`. No Zustand means Context; Zustand present means one store per instance (`REACT-BP-05`). State used by components that are not nested in one another moves into a dedicated provider at their closest common ancestor; consumers only need to be inside its boundary (`REACT-BP-34`). Details in [composition.md](references/composition.md).
3. Before `cache`: three pieces of evidence (`REACT-BP-06`), and it is for Server Components only. In a client app the answer is `useMemo` under `REACT-PERF-01`, or `tanstack-query` for remote data.
4. Async: start independent work together, start early and await late (`REACT-BP-07..09`).
5. The JS rules of note § 10 are gated: apply them only on a hot path or with evidence.
6. Every rule's Bridge names the stack skill to load next; the list is in [bridges.md](references/bridges.md).

### 3. Review

Order of attack comes from [React - Performance and Concurrency](../../docs/react/react-performance-and-concurrency.md) § 1: state placement and composition before anything in § 10. A gated rule on cold code is not a finding. When another skill already owns the rule (see [conflicts.md](references/conflicts.md)), cite it and stop.

### 4. Report

```
`RULE-ID` — file:line
<what is wrong, one sentence>
Fix: <concrete change>
See React - Best Practices § <section>.
```

An ID exists elsewhere: cite the canonical one, never a `REACT-BP-*` copy. Never cite an alias from [React.js](../../docs/react/react-js.md) § 6.2. No ID: "Suggestions (no rule)". Never invent a `REACT-BP-*`. Declare what was not verified; silence reads as approval.

After editing the note, run `scripts/generate-id-map.sh`, then `scripts/check-consistency.sh`.

## Related skills

| Layer | Skill |
| --- | --- |
| remote data, cache, `select`, parallel queries | `tanstack-query` |
| routes, loaders, search params | `tanstack-router` |
| API handlers, per-request state | `elysia-build` |
| lists with per-item data, N+1 | no skill (`DRZ-QUERY`, `DRZ-RQB`) |
| runtime, module-level setup | `bun-runtime` |
| component interior · structure | `react-review` · `react-structure` |
| bundle splitting · Suspense boundaries for progressive streaming | `react-bundle` |
