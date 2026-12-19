---
description: Which TanStack skill owns the mechanics behind each REACT-BUNDLE rule.
---

# Bridges — rule to TanStack skill

The rule states the principle; the skill in the right column owns the mechanics. Never restate its API here.

| Rule | Skill | What it owns | IDs |
| --- | --- | --- | --- |
| `REACT-BUNDLE-01` | `tanstack-query` | prefetch without `await`, `useSuspenseQuery` | `TSR-LOAD-01` |
| `REACT-BUNDLE-02` | `tanstack-query` | independent suspense queries | `TSQ-SSR-02` |
| `REACT-BUNDLE-03` | `tanstack-router` | `loader` for critical data, pending UI (`pendingComponent`, `pendingMs`) | `TSR-LOAD-01`, `TSR-LOAD-08` |
| `REACT-BUNDLE-01`, `REACT-BUNDLE-02` | `tanstack-query` | Error Boundary with retry over queries | `TSQ-SSR-03` |
| `REACT-BUNDLE-04` | `tanstack-router` | `autoCodeSplitting`, `.lazy.tsx` | `TSR-SPLIT-01`, `TSR-SPLIT-02` |
| `REACT-BUNDLE-05` | none | | |
| `REACT-BUNDLE-06` | none | | |
| `REACT-BUNDLE-07` | none | | |
| `REACT-BUNDLE-08` | `tanstack-router` | `defaultPreload: 'intent'`, preload bounds | `TSR-NAV-07` |
| `REACT-BUNDLE-09` | none (local barrels: `react-structure`) | | `REACT-ARCH-02` |
