---
description: The fixed tier order with severity, IDs, probe coverage and whether a measurement is needed.
---

# Tiers: order, severity, coverage

The order is fixed. The IDs are cited, never restated: the rule text is in `react-bundle.md`, `react-best-practices.md` and the existing React and TanStack notes. `scripts/audit.sh` holds the same mapping (one table, `TIERS`); keep both in step.

| Tier | Name | Severity | IDs | Probe that covers it | Needs measurement |
| --- | --- | --- | --- | --- | --- |
| 0 | Environment | n/a | React version, Compiler, StrictMode, SSR, Zustand, TanStack | `audit.sh` environment block | no |
| 1 | Waterfalls | CRITICAL | `REACT-BUNDLE-01..03`, `REACT-BP-07..09`, `REACT-ASYNC-01/06/08`, `REACT-EFFECT-06` | react-bundle (page awaits), react-best-practices (sequential awaits), Effect fetch | no, structural |
| 2 | Bundle size | CRITICAL | `REACT-BUNDLE-04..09`, `REACT-ASYNC-04/05`, `REACT-DOM-07` | react-bundle (heavy static imports, `lazy`) | no, structural |
| 3 | Server | HIGH | `REACT-BP-10..13`, `TSQ-SSR-04` | react-best-practices, tanstack-review; skipped without server code | claim of "slow": yes |
| 4 | Client data fetching | MEDIUM-HIGH | `REACT-BP-14..18`, `REACT-PAT-03`, `REACT-UTIL-03/04` | react-best-practices; tanstack-review (bridge) when TanStack is present | claim of "slow": yes |
| 5 | Re-renders | MEDIUM | `REACT-BP-01..05`, `REACT-BP-19..21`, `REACT-BP-34`, `REACT-PAT-01/02/04`, `REACT-STATE-01/04/07/08`, `REACT-PERF-01..06/10` | react-best-practices | yes (`REACT-PERF-11..19`) |
| 6 | Rendering | MEDIUM | `REACT-BP-22..25`, `REACT-PERF-07/09`, `REACT-ASYNC-02/10` | react-best-practices | yes |
| 7 | JS micro-optimization | LOW-MEDIUM | `REACT-BP-26..33` | react-best-practices (few) | yes, and only on a hot path |

## What no probe sees (read by hand)

| Tier | Read for |
| --- | --- |
| 1 | an `await` in a layout or loader shared by many routes; a child that fetches only after its parent's data returns; a Suspense boundary that wraps the whole page instead of the slow part |
| 2 | a barrel that pulls a whole library; a dependency imported eagerly that only one rare path uses; the real chunk sizes (a build analyzer, not the source) |
| 3 | per-request versus module-scope state outside `QueryClient`; sequential external calls hidden behind helper functions |
| 4 | the same remote data fetched by two components under different keys; fetch-on-render chains |
| 5 | a context value that changes on every render; state held too high; derived state inside Effects across files |
| 6 | large lists with no virtualization or `content-visibility`; conditional rendering that remounts |
| 7 | the hot path itself: no probe knows which loop is hot |

## Collisions

- `tanstack-query` and `tanstack-router` win over `react-best-practices` and `react-bundle` where `../../react-best-practices/references/conflicts.md` and `../../react-bundle/references/precedence.md` say so.
- `drizzle-query` wins for per-row database reads in tier 3.
- A React Compiler that is active removes `REACT-PERF-02` rows from tier 5.
