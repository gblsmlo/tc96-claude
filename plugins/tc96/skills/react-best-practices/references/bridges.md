---
description: Which stack skill implements each REACT-BP rule.
---

# Bridges: rule to stack skill

A router, not a copy. The rule text is in [React - Best Practices](../../../docs/react/react-best-practices.md); this table says which stack skill implements it. When the stack skill and a rule here disagree, `conflicts.md` decides.

| Rule | Note section | Stack skill |
| --- | --- | --- |
| `REACT-PAT-01` derive in render | § 2.1 | `tanstack-query` (`select`) |
| `REACT-BP-01` derived booleans | § 2.2 | `tanstack-query`, `tanstack-router` (`select`) |
| `REACT-BP-02` hoist static JSX | § 2.3 | `bun-runtime` (toolchain only) |
| `REACT-BP-03` hoist defaults | § 2.4 | `tanstack-query` (`data ?? NO_ITEMS`) |
| `REACT-BP-04` condition on the element | § 2.5 | `tanstack-router` |
| `REACT-BP-05` compound state | § 3.1 | `tanstack-query` (remote data stays out of the store) |
| `REACT-BP-34` dedicated provider | § 3.2 | `tanstack-query` (server data read directly), `tanstack-router` (shareable state in search params) |
| `REACT-BP-06` `cache` evidence | § 4 | `tanstack-query` (remote data), `elysia-build` |
| `REACT-BP-07..09` waterfalls | § 5 | `tanstack-router` (loaders), `tanstack-query` (`useSuspenseQueries`), `elysia-build` |
| `REACT-BP-10..12` server state, I/O, caches | § 6 | `elysia-build` (`TSQ-SSR-04` for the client) |
| `REACT-BP-13` per-item external calls | § 6 | `drizzle-query` wins for the database |
| `REACT-BP-14` dedupe by key | § 7 | `tanstack-query` |
| `REACT-BP-15..18` listeners, storage | § 7 | `tanstack-router` (search params before storage) |
| `REACT-BP-19..21` re-render | § 8 | `tanstack-query` (`select`) |
| `REACT-BP-22..25` rendering | § 9 | `tanstack-router` (`pendingComponent`), `tanstack-query` (`placeholderData`) |
| `REACT-BP-26..33` JS (gated) | § 10 | `drizzle-query` (do it in the database), `bun-runtime` |
| initialize once, `useEffectEvent` | § 11 | `bun-runtime`, `tanstack-router` |
