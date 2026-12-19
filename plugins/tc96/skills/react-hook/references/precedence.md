---
description: Which skill wins when a Hook rule meets another skill.
---

# Precedence: who wins when a Hook rule meets another skill

A router, not a copy: the decision lives in [React - Hook Authoring](../../../docs/react/react-hook-authoring.md) § 8. When this skill and a stack skill disagree, this table says who wins.

| Topic | Here | The other skill | Winner |
| --- | --- | --- | --- |
| a Hook that fetches, caches or mutates remote data | `react-hook` shapes a Hook | `tanstack-query` owns the Hook (`useQuery`, `useMutation`) | `tanstack-query`. A custom Hook only wraps a query Hook; never `useState` + Effect (`REACT-PAT-03`, `REACT-EFFECT-06`). |
| a Hook that reads route, params or search | `react-hook` | `tanstack-router` owns route Hooks | `tanstack-router`. State in the URL is never copied into `useState` (`REACT-PAT-10`). |
| render cost, memoization of returned functions | `REACT-HK-04` | `react-best-practices`: `REACT-PERF-01`, `REACT-PERF-02` | `react-best-practices`. Compiler first; a hand-written `useCallback` is not a finding under an active Compiler. |
| provider placement | `REACT-HK-01` is the interface | `react-best-practices`: `REACT-BP-34` is the placement | Both apply; neither restates the other. |
| `useEffectEvent` versus a latest-ref | `REACT-HK-02` | `react-best-practices` § 11 prefers `useEffectEvent` | `REACT-HK-02` for callers outside an Effect; § 11 for callers inside one. |
| form state | `react-hook` | `react-form` | `react-form`. |
| a verdict on a diff | the probes and the rules | `react-review` | `react-review` issues the verdict; this skill supplies the IDs. |
