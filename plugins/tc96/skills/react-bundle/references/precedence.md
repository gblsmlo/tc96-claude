---
description: Which rule wins when a REACT-BUNDLE principle collides with a TanStack rule.
---

# Precedence — TanStack wins

When a `REACT-BUNDLE-*` principle collides with a TanStack rule, the TanStack rule wins. The authoritative table is [React - Bundle Size and Progressive Rendering](../../../docs/react/react-bundle.md) § 4; this file is its copy for routing, and the note wins.

| Principle here | TanStack rule | Resolution |
| --- | --- | --- |
| `REACT-BUNDLE-01`, `REACT-BUNDLE-03` | `TSR-LOAD-01` | Critical data stays in the `loader`. Secondary data is not awaited there: started without `await`, read in its own boundary. |
| `REACT-BUNDLE-04` | `TSR-SPLIT-01`, `TSR-SPLIT-02`, `TSR-SPLIT-06` | Route code is split by `autoCodeSplitting` or `.lazy.tsx`. Hand-written `lazy` is for components inside a route. |
| `REACT-BUNDLE-08` | `TSR-NAV-07` | Links use the router's preload (`defaultPreload: 'intent'`); the hand-written handler is for non-link triggers. |
| `REACT-BUNDLE-02` | `TSQ-SSR-02` | Independent suspense queries become sibling components or `useSuspenseQueries`. |
| `REACT-BUNDLE-01` | `TSQ-SSR-03` | The Error Boundary over queries is wired as `tanstack-query` says. |

Sources: `docs/tanstack/tanstack-router-data-loading.md`, `docs/tanstack/tanstack-router-route-context-and-code-splitting.md`, `docs/tanstack/tanstack-query-suspense-and-ssr.md`.
