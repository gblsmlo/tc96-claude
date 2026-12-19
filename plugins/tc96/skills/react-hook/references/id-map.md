---
generated-by: .claude/skills/react-hook/scripts/generate-id-map.sh
description: Where each rule this skill cites is declared: ID to note and section. A router, never a copy of the rule.
generated-at: 2026-11-30
---

# ID map: where each rule this skill cites lives

Regenerate with `bash .claude/skills/react-hook/scripts/generate-id-map.sh`.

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
| `REACT-BP-05` | [React - Best Practices](../../../docs/react/react-best-practices.md) | 3. Composition |
| `REACT-BP-15` | [React - Best Practices](../../../docs/react/react-best-practices.md) | 7. Client data |
| `REACT-BP-18` | [React - Best Practices](../../../docs/react/react-best-practices.md) | 7. Client data |
| `REACT-BP-34` | [React - Best Practices](../../../docs/react/react-best-practices.md) | 3. Composition |
| `REACT-EFFECT-01` | [React - Effects and Synchronization](../../../docs/react/react-effects-and-synchronization.md) | 1. Concept: an Effect is synchronization, not "code that runs afterwards" |
| `REACT-EFFECT-02` | [React - Effects and Synchronization](../../../docs/react/react-effects-and-synchronization.md) | 2. The dependency array |
| `REACT-EFFECT-03` | [React - Effects and Synchronization](../../../docs/react/react-effects-and-synchronization.md) | 2. The dependency array |
| `REACT-EFFECT-05` | [React - Effects and Synchronization](../../../docs/react/react-effects-and-synchronization.md) | 3. When **not** to use an Effect |
| `REACT-EFFECT-06` | [React - Effects and Synchronization](../../../docs/react/react-effects-and-synchronization.md) | 3. When **not** to use an Effect |
| `REACT-EFFECT-07` | [React - Effects and Synchronization](../../../docs/react/react-effects-and-synchronization.md) | 4. `useEffectEvent` |
| `REACT-EFFECT-08` | [React - Effects and Synchronization](../../../docs/react/react-effects-and-synchronization.md) | 4. `useEffectEvent` |
| `REACT-EFFECT-09` | [React - Effects and Synchronization](../../../docs/react/react-effects-and-synchronization.md) | 4. `useEffectEvent` |
| `REACT-EFFECT-10` | [React - Effects and Synchronization](../../../docs/react/react-effects-and-synchronization.md) | 5. The three variants |
| `REACT-HK-01` | [React - Hook Authoring](../../../docs/react/react-hook-authoring.md) | 3. Shape of a shared Hook |
| `REACT-HK-02` | [React - Hook Authoring](../../../docs/react/react-hook-authoring.md) | 4. Latest value for a callback |
| `REACT-HK-03` | [React - Hook Authoring](../../../docs/react/react-hook-authoring.md) | 5. Reset state on identity change |
| `REACT-HK-04` | [React - Hook Authoring](../../../docs/react/react-hook-authoring.md) | 6. Stable API |
| `REACT-HK-05` | [React - Hook Authoring](../../../docs/react/react-hook-authoring.md) | 7. External subscriptions |
| `REACT-HOOK-04` | [React - Hooks](../../../docs/react/react-hooks.md) | 4. Custom Hooks |
| `REACT-HOOK-05` | [React - Hooks](../../../docs/react/react-hooks.md) | 4. Custom Hooks |
| `REACT-HOOK-06` | [React - Hooks](../../../docs/react/react-hooks.md) | 4. Custom Hooks |
| `REACT-HOOK-07` | [React - Hooks](../../../docs/react/react-hooks.md) | 4. Custom Hooks |
| `REACT-PAT-01` | [React - Patterns](../../../docs/react/react-patterns.md) | 2. State ownership and placement |
| `REACT-PAT-02` | [React - Patterns](../../../docs/react/react-patterns.md) | 2. State ownership and placement |
| `REACT-PAT-03` | [React - Patterns](../../../docs/react/react-patterns.md) | 2. State ownership and placement |
| `REACT-PAT-10` | [React - Patterns](../../../docs/react/react-patterns.md) | 2. State ownership and placement |
| `REACT-PERF-01` | [React - Performance and Concurrency](../../../docs/react/react-performance-and-concurrency.md) | 1. The rule that comes before all others |
| `REACT-PERF-02` | [React - Performance and Concurrency](../../../docs/react/react-performance-and-concurrency.md) | 1. The rule that comes before all others |
| `REACT-REF-01` | [React - Refs and DOM](../../../docs/react/react-refs-and-dom.md) | 1. `useRef`: memory that does not redraw |
| `REACT-REF-02` | [React - Refs and DOM](../../../docs/react/react-refs-and-dom.md) | 1. `useRef`: memory that does not redraw |
| `REACT-STATE-01` | [React - State and Reactivity](../../../docs/react/react-state-and-reactivity.md) | 1. Concept: state is a snapshot |
| `REACT-STATE-04` | [React - State and Reactivity](../../../docs/react/react-state-and-reactivity.md) | 1. Concept: state is a snapshot |
| `REACT-STATE-05` | [React - State and Reactivity](../../../docs/react/react-state-and-reactivity.md) | 2. `useState` × `useReducer` |
| `REACT-STATE-06` | [React - State and Reactivity](../../../docs/react/react-state-and-reactivity.md) | 2. `useState` × `useReducer` |
| `REACT-STATE-08` | [React - State and Reactivity](../../../docs/react/react-state-and-reactivity.md) | 3. Context |
| `REACT-UTIL-01` | [React - Utility Hooks](../../../docs/react/react-utility-hooks.md) | 1. `useId` |
| `REACT-UTIL-02` | [React - Utility Hooks](../../../docs/react/react-utility-hooks.md) | 1. `useId` |
| `REACT-UTIL-03` | [React - Utility Hooks](../../../docs/react/react-utility-hooks.md) | 2. `useSyncExternalStore` |
| `REACT-UTIL-04` | [React - Utility Hooks](../../../docs/react/react-utility-hooks.md) | 2. `useSyncExternalStore` |
| `REACT-UTIL-05` | [React - Utility Hooks](../../../docs/react/react-utility-hooks.md) | 2. `useSyncExternalStore` |
