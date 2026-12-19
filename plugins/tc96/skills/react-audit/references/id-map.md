---
generated-by: .claude/skills/react-audit/scripts/generate-id-map.sh
description: Where each rule the audit cites is declared: ID to note and section. A router, never a copy of the rule.
generated-at: 2026-11-30
---

# ID map: where each rule this audit cites lives

Regenerate with `bash .claude/skills/react-audit/scripts/generate-id-map.sh`.

## Aliases: never cite one

From [React.js](../../../docs/react/react-js.md) § 6.2. Cite the canonical ID; an alias in a finding is an invalid finding.

| Principle | Canonical | Aliases |
| --- | --- | --- |
| A derivable value never becomes state | `REACT-PAT-01` | `REACT-STATE-03`, `REACT-EFFECT-04` |
| An expected error is state, not an exception for a boundary | `REACT-ASYNC-09` | `REACT-PAT-07`, `REACT-FORM-03` |
| A Server Function validates and authorizes at the boundary | `REACT-RSC-06` | `REACT-PAT-09`, `REACT-FORM-08` |
| `'use client'` as low as possible | `REACT-RSC-03` | `REACT-PAT-08` |
| Props and state are never mutated | `REACT-PURE-03` | `REACT-STATE-02` |

## Index

| ID | Note | Section |
| --- | --- | --- |
| `REACT-ASYNC-01` | [React - Suspense and Async](../../../docs/react/react-suspense-and-async.md) | 1. Concept: waiting as a position in the tree |
| `REACT-ASYNC-02` | [React - Suspense and Async](../../../docs/react/react-suspense-and-async.md) | 1. Concept: waiting as a position in the tree |
| `REACT-ASYNC-04` | [React - Suspense and Async](../../../docs/react/react-suspense-and-async.md) | 2. `lazy` |
| `REACT-BP-01` | [React - Best Practices](../../../docs/react/react-best-practices.md) | 2. Important practices |
| `REACT-BP-05` | [React - Best Practices](../../../docs/react/react-best-practices.md) | 3. Composition |
| `REACT-BP-07` | [React - Best Practices](../../../docs/react/react-best-practices.md) | 5. Waterfalls |
| `REACT-BP-10` | [React - Best Practices](../../../docs/react/react-best-practices.md) | 6. Server |
| `REACT-BP-14` | [React - Best Practices](../../../docs/react/react-best-practices.md) | 7. Client data |
| `REACT-BP-19` | [React - Best Practices](../../../docs/react/react-best-practices.md) | 8. Re-render |
| `REACT-BP-22` | [React - Best Practices](../../../docs/react/react-best-practices.md) | 9. Rendering |
| `REACT-BP-26` | [React - Best Practices](../../../docs/react/react-best-practices.md) | 10. JavaScript (gated) |
| `REACT-BP-34` | [React - Best Practices](../../../docs/react/react-best-practices.md) | 3. Composition |
| `REACT-BUNDLE-01` | [React - Bundle Size and Progressive Rendering](../../../docs/react/react-bundle.md) | 2. Progressive rendering with Suspense |
| `REACT-BUNDLE-04` | [React - Bundle Size and Progressive Rendering](../../../docs/react/react-bundle.md) | 3. Bundle size |
| `REACT-DOM-07` | [React - Rendering and Entrypoints](../../../docs/react/react-rendering-and-entrypoints.md) | 4. Resource preloading |
| `REACT-EFFECT-06` | [React - Effects and Synchronization](../../../docs/react/react-effects-and-synchronization.md) | 3. When **not** to use an Effect |
| `REACT-PAT-01` | [React - Patterns](../../../docs/react/react-patterns.md) | 2. State ownership and placement |
| `REACT-PAT-03` | [React - Patterns](../../../docs/react/react-patterns.md) | 2. State ownership and placement |
| `REACT-PERF-01` | [React - Performance and Concurrency](../../../docs/react/react-performance-and-concurrency.md) | 1. The rule that comes before all others |
| `REACT-PERF-02` | [React - Performance and Concurrency](../../../docs/react/react-performance-and-concurrency.md) | 1. The rule that comes before all others |
| `REACT-PERF-07` | [React - Performance and Concurrency](../../../docs/react/react-performance-and-concurrency.md) | 6. `<Activity>` |
| `REACT-PERF-11` | [React - Performance Measurement](../../../docs/react/react-performance-measurement.md) | 1. Two kinds of number |
| `REACT-PERF-12` | [React - Performance Measurement](../../../docs/react/react-performance-measurement.md) | 1. Two kinds of number |
| `REACT-PERF-13` | [React - Performance Measurement](../../../docs/react/react-performance-measurement.md) | 2. Order: baseline first |
| `REACT-STATE-01` | [React - State and Reactivity](../../../docs/react/react-state-and-reactivity.md) | 1. Concept: state is a snapshot |
| `REACT-UTIL-03` | [React - Utility Hooks](../../../docs/react/react-utility-hooks.md) | 2. `useSyncExternalStore` |
| `TSQ-SSR-04` | [TanStack Query - Suspense and SSR](../../../docs/tanstack/tanstack-query-suspense-and-ssr.md) | 3. SSR: the two approaches |
