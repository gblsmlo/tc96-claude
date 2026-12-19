---
name: react-bundle
description: Applies framework-free React rules for bundle size and progressive Suspense boundaries, citing REACT-BUNDLE-*. Not for other performance (react-best-practices), routes or queries (tanstack-router, tanstack-query) or measuring (react-audit).
docs:
  - /reactjs/react.dev
  - ../../docs/react/react-bundle.md
tags:
  - skill
  - react
  - bundle
  - suspense
rules:
  - REACT-ARCH
  - REACT-ASYNC
  - REACT-BUNDLE
  - REACT-DOM
  - TSQ-SSR
  - TSR-LOAD
  - TSR-NAV
  - TSR-SPLIT
---

# react-bundle

Decide what blocks the first paint, where a Suspense boundary goes, and what to download and when. The skill holds no rule text: the note wins, and the `REACT-BUNDLE-*` rules are declared only there. No framework API appears here; where a router or a query library owns the mechanics the rule states the principle and a TanStack skill owns the fix. Bundle size is optimized after it is measured: if nobody has measured, say so before changing code.

## References

| File | Holds | Read at |
| --- | --- | --- |
| [React - Bundle Size and Progressive Rendering](../../docs/react/react-bundle.md) § 1 | the two questions | always |
| [React - Bundle Size and Progressive Rendering](../../docs/react/react-bundle.md) § 2 | `REACT-BUNDLE-01..03`, progressive rendering; with `REACT-ASYNC-01`, `-02`, `-06`, `-08`, `-10` | step 2 |
| [React - Bundle Size and Progressive Rendering](../../docs/react/react-bundle.md) § 3 | `REACT-BUNDLE-04..09`, bundle size; with `REACT-ASYNC-04`, `-05`, `REACT-DOM-07` | step 3 |
| [React - Bundle Size and Progressive Rendering](../../docs/react/react-bundle.md) § 4 | precedence over TanStack | always |
| `REACT-DOM-04`, `REACT-DOM-05` | SSR projects only | step 3, when the project renders on a server |
| [id-map.md](references/id-map.md) | ID to note and section, generated | step 4, before citing |
| [precedence.md](references/precedence.md) | what wins when a rule meets a TanStack rule | step 2 point 4, on a collision |
| [bridges.md](references/bridges.md) | rule to TanStack skill and ID | step 4, to name the owner of the fix |
| `scripts/probes.sh`, `scripts/check-consistency.sh` | the probes of step 1; the ID check after editing | step 1; after editing |
| project `docs/foundations/` and `docs/stack/` | the rules in force for the prefixes in `rules:`; the plugin note is the fallback | before the first step |

## When this skill stops or hands over

| Case | Do |
| --- | --- |
| Re-renders, `Promise.all` and `await` placement inside a function, other performance | `react-best-practices`. |
| Route code splitting, `loader`, preload of links | `tanstack-router`. |
| Prefetch, `useSuspenseQuery`, query errors | `tanstack-query`. |
| Is the bundle really the problem? | `react-audit` measures first. |
| Local barrels, folders, who imports whom | `react-structure`. |
| A rule would need a TanStack rule restated, a framework API or a new rule here | Do not; point to the TanStack skill, or add the rule in the note. |
| The project's doc for a prefix in `rules:` has another major version, or lists the rule in `local-changes` | Follow the project and report the difference. |

## Steps

| Task | Run |
| --- | --- |
| a page waits for all its data | steps 1, 2 |
| choose where boundaries go | step 2 |
| a chunk is too big, or a dependency is heavy | steps 1, 3 |
| write new code | steps 3, 4 |
| review a diff | steps 1 to 4 |

### 1. Probe

```bash
bash "${CLAUDE_SKILL_DIR}/scripts/probes.sh" <target>
```

`<target>` is the changed directory, or `src`. Each hit prints `file:line` and the ID. A probe points; it is not a finding. Read the passage first. Probes are heuristics: the `lazy` without `Suspense` probe looks at one file only.

### 2. Progressive rendering

1. Find every `await` that runs before the first `return` of a page: `REACT-BUNDLE-01`.
2. Split the data into critical and secondary: `REACT-BUNDLE-03`. Critical blocks; secondary starts without `await` and is read in its own boundary.
3. One slow source per boundary: `REACT-BUNDLE-02`, with the boundary rules of `REACT-ASYNC-01`, `-02`, `-08`.
4. In a routed app, read [precedence.md](references/precedence.md) before touching a `loader`.

### 3. Bundle

`REACT-BUNDLE-04` heavy component → `lazy`; `-05` single-action module → `import()` in the handler; `-06` third-party script → after the first paint; `-07` static import paths; `-08` preload on intent; `-09` subpath of a heavy third-party package. Local feature barrels are out of scope (`REACT-ARCH-02`).

### 4. Report

```
`RULE-ID` — file:line
<what is wrong, one sentence>
Fix: <concrete change>
See React - Bundle Size and Progressive Rendering § <section>.
```

An ID declared in the note is a finding. Anything else is "Suggestions (no rule)". Never invent a `REACT-BUNDLE-*`. A rule whose Bridge points to a TanStack skill is reported with that skill named as the owner of the fix. After editing the skill or the note, run `scripts/check-consistency.sh`.

## Related skills

| Layer | Skill |
| --- | --- |
| other performance practices | `react-best-practices` |
| routing and loaders · queries | `tanstack-router` · `tanstack-query` |
| measurement | `react-audit` |
| local barrels and layers | `react-structure` |
