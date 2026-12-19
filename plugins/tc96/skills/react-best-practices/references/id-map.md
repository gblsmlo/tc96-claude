---
generated-by: .claude/skills/react-best-practices/scripts/generate-id-map.sh
description: Where each rule this skill cites is declared: ID to note and section. A router, never a copy of the rule.
generated-at: 2026-11-30
---

# ID map: where each rule this skill cites lives

Regenerate with `bash .claude/skills/react-best-practices/scripts/generate-id-map.sh`.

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

| ID | Note | Section | Severity |
| --- | --- | --- | --- |
| `REACT-ARCH-09` | [React feature folder](../../../docs/react/react-feature-folder.md) | 4. Normative rules (`REACT-ARCH-*`) | — |
| `REACT-ASYNC-01` | [React - Suspense and Async](../../../docs/react/react-suspense-and-async.md) | 1. Concept: waiting as a position in the tree | — |
| `REACT-ASYNC-02` | [React - Suspense and Async](../../../docs/react/react-suspense-and-async.md) | 1. Concept: waiting as a position in the tree | — |
| `REACT-ASYNC-06` | [React - Suspense and Async](../../../docs/react/react-suspense-and-async.md) | 3. `use` | — |
| `REACT-ASYNC-08` | [React - Suspense and Async](../../../docs/react/react-suspense-and-async.md) | 4. Error Boundaries | — |
| `REACT-ASYNC-10` | [React - Suspense and Async](../../../docs/react/react-suspense-and-async.md) | 5. Suspense + transitions | — |
| `REACT-BP-01` | [React - Best Practices](../../../docs/react/react-best-practices.md) | 2. Important practices | medium |
| `REACT-BP-02` | [React - Best Practices](../../../docs/react/react-best-practices.md) | 2.3 Hoist static JSX | medium |
| `REACT-BP-03` | [React - Best Practices](../../../docs/react/react-best-practices.md) | 2. Important practices | medium |
| `REACT-BP-04` | [React - Best Practices](../../../docs/react/react-best-practices.md) | 2. Important practices | medium |
| `REACT-BP-05` | [React - Best Practices](../../../docs/react/react-best-practices.md) | 3. Composition | medium |
| `REACT-BP-06` | [React - Best Practices](../../../docs/react/react-best-practices.md) | 4. React `cache` | medium |
| `REACT-BP-07` | [React - Best Practices](../../../docs/react/react-best-practices.md) | 5. Waterfalls | blocking |
| `REACT-BP-08` | [React - Best Practices](../../../docs/react/react-best-practices.md) | 5. Waterfalls | blocking |
| `REACT-BP-09` | [React - Best Practices](../../../docs/react/react-best-practices.md) | 5. Waterfalls | blocking |
| `REACT-BP-10` | [React - Best Practices](../../../docs/react/react-best-practices.md) | 6. Server | high |
| `REACT-BP-11` | [React - Best Practices](../../../docs/react/react-best-practices.md) | 6. Server | high |
| `REACT-BP-12` | [React - Best Practices](../../../docs/react/react-best-practices.md) | 6. Server | high |
| `REACT-BP-13` | [React - Best Practices](../../../docs/react/react-best-practices.md) | 6. Server | high |
| `REACT-BP-14` | [React - Best Practices](../../../docs/react/react-best-practices.md) | 7. Client data | medium |
| `REACT-BP-15` | [React - Best Practices](../../../docs/react/react-best-practices.md) | 7. Client data | medium |
| `REACT-BP-16` | [React - Best Practices](../../../docs/react/react-best-practices.md) | 7. Client data | medium |
| `REACT-BP-17` | [React - Best Practices](../../../docs/react/react-best-practices.md) | 7. Client data | medium |
| `REACT-BP-18` | [React - Best Practices](../../../docs/react/react-best-practices.md) | 7. Client data | medium |
| `REACT-BP-19` | [React - Best Practices](../../../docs/react/react-best-practices.md) | 8. Re-render | medium |
| `REACT-BP-20` | [React - Best Practices](../../../docs/react/react-best-practices.md) | 8. Re-render | medium |
| `REACT-BP-21` | [React - Best Practices](../../../docs/react/react-best-practices.md) | 8. Re-render | medium |
| `REACT-BP-22` | [React - Best Practices](../../../docs/react/react-best-practices.md) | 9. Rendering | medium |
| `REACT-BP-23` | [React - Best Practices](../../../docs/react/react-best-practices.md) | 9. Rendering | medium |
| `REACT-BP-24` | [React - Best Practices](../../../docs/react/react-best-practices.md) | 9. Rendering | medium |
| `REACT-BP-25` | [React - Best Practices](../../../docs/react/react-best-practices.md) | 9. Rendering | medium |
| `REACT-BP-26` | [React - Best Practices](../../../docs/react/react-best-practices.md) | 10. JavaScript (gated) | low |
| `REACT-BP-27` | [React - Best Practices](../../../docs/react/react-best-practices.md) | 10. JavaScript (gated) | low |
| `REACT-BP-28` | [React - Best Practices](../../../docs/react/react-best-practices.md) | 10. JavaScript (gated) | low |
| `REACT-BP-29` | [React - Best Practices](../../../docs/react/react-best-practices.md) | 10. JavaScript (gated) | low |
| `REACT-BP-30` | [React - Best Practices](../../../docs/react/react-best-practices.md) | 10. JavaScript (gated) | low |
| `REACT-BP-31` | [React - Best Practices](../../../docs/react/react-best-practices.md) | 10. JavaScript (gated) | low |
| `REACT-BP-32` | [React - Best Practices](../../../docs/react/react-best-practices.md) | 10. JavaScript (gated) | low |
| `REACT-BP-33` | [React - Best Practices](../../../docs/react/react-best-practices.md) | 10. JavaScript (gated) | low |
| `REACT-BP-34` | [React - Best Practices](../../../docs/react/react-best-practices.md) | 3. Composition | high |
| `REACT-DOM-06` | [React - Rendering and Entrypoints](../../../docs/react/react-rendering-and-entrypoints.md) | 3. `<StrictMode>` | — |
| `REACT-DOM-07` | [React - Rendering and Entrypoints](../../../docs/react/react-rendering-and-entrypoints.md) | 4. Resource preloading | — |
| `REACT-EFFECT-02` | [React - Effects and Synchronization](../../../docs/react/react-effects-and-synchronization.md) | 2. The dependency array | — |
| `REACT-EFFECT-06` | [React - Effects and Synchronization](../../../docs/react/react-effects-and-synchronization.md) | 3. When **not** to use an Effect | — |
| `REACT-EFFECT-08` | [React - Effects and Synchronization](../../../docs/react/react-effects-and-synchronization.md) | 4. `useEffectEvent` | — |
| `REACT-HK-02` | [React - Hook Authoring](../../../docs/react/react-hook-authoring.md) | 4. Latest value for a callback | — |
| `REACT-PAT-01` | [React - Patterns](../../../docs/react/react-patterns.md) | 2. State ownership and placement | — |
| `REACT-PAT-02` | [React - Patterns](../../../docs/react/react-patterns.md) | 2. State ownership and placement | — |
| `REACT-PAT-03` | [React - Patterns](../../../docs/react/react-patterns.md) | 2. State ownership and placement | — |
| `REACT-PAT-04` | [React - Patterns](../../../docs/react/react-patterns.md) | 3. Composition | — |
| `REACT-PAT-10` | [React - Patterns](../../../docs/react/react-patterns.md) | 2. State ownership and placement | — |
| `REACT-PERF-01` | [React - Performance and Concurrency](../../../docs/react/react-performance-and-concurrency.md) | 1. The rule that comes before all others | — |
| `REACT-PERF-02` | [React - Performance and Concurrency](../../../docs/react/react-performance-and-concurrency.md) | 1. The rule that comes before all others | — |
| `REACT-PERF-03` | [React - Performance and Concurrency](../../../docs/react/react-performance-and-concurrency.md) | 3. Memoization | — |
| `REACT-PERF-09` | [React - Performance and Concurrency](../../../docs/react/react-performance-and-concurrency.md) | 5. Reduce the rendered volume | — |
| `REACT-PURE-03` | [React - Rules of React](../../../docs/react/react-rules-of-react.md) | 2. Components and Hooks must be pure | — |
| `REACT-REF-01` | [React - Refs and DOM](../../../docs/react/react-refs-and-dom.md) | 1. `useRef`: memory that does not redraw | — |
| `REACT-REF-02` | [React - Refs and DOM](../../../docs/react/react-refs-and-dom.md) | 1. `useRef`: memory that does not redraw | — |
| `REACT-STATE-01` | [React - State and Reactivity](../../../docs/react/react-state-and-reactivity.md) | 1. Concept: state is a snapshot | — |
| `REACT-STATE-04` | [React - State and Reactivity](../../../docs/react/react-state-and-reactivity.md) | 1. Concept: state is a snapshot | — |
| `REACT-STATE-07` | [React - State and Reactivity](../../../docs/react/react-state-and-reactivity.md) | 3. Context | — |
| `REACT-STATE-08` | [React - State and Reactivity](../../../docs/react/react-state-and-reactivity.md) | 3. Context | — |
| `REACT-UTIL-03` | [React - Utility Hooks](../../../docs/react/react-utility-hooks.md) | 2. `useSyncExternalStore` | — |
| `REACT-UTIL-04` | [React - Utility Hooks](../../../docs/react/react-utility-hooks.md) | 2. `useSyncExternalStore` | — |
| `TSQ-SSR-04` | [TanStack Query - Suspense and SSR](../../../docs/tanstack/tanstack-query-suspense-and-ssr.md) | 3. SSR: the two approaches | — |
