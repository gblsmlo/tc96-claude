---
description: Which skill wins when a REACT-BP rule meets a stack skill.
---

# Conflicts with the tc96 stack skills

A router, not a copy: the decision lives in the note ([React - Best Practices](../../../docs/react/react-best-practices.md) § 12). When this skill and a stack skill disagree, this table says who wins.

| Topic | Here | The stack skill | Winner |
| --- | --- | --- | --- |
| remote data dedup | `REACT-BP-14`: dedupe by key | `tanstack-query` dedupes by `queryKey` | `tanstack-query`. Never a manual cache, `Map` or module variable for remote data. |
| subscribe to a derived value | `REACT-BP-01`: principle | `select` in `tanstack-query` / `tanstack-router` | Principle here; implementation is `select`. |
| list plus per-item data | `REACT-BP-13`: parallel external calls | `drizzle-query`: one query, `with`/join | `drizzle-query`. `Promise.all` only for independent external calls, never for per-row database reads. |
| Zustand store | `REACT-BP-05`: one store per instance | `tanstack-query` owns server state | A store never holds remote data (`REACT-PAT-03`); `tanstack-query` wins. |
| memoization | `REACT-BP-02`, `-21` | `REACT-PERF-01`, `REACT-PERF-02` | `REACT-PERF-01`/`-02` stand: evidence first, check the React Compiler first. |
