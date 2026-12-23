---
name: react-performance
description: 'Measures, then fixes a slow render, a large bundle or a slow interaction in a React 19 app (render-count harness, Profiler, memo, useMemo, useCallback, React Compiler, useTransition, useDeferredValue, Activity, virtualization, lazy and Suspense, dynamic import, preload on intent), against the REACT-PERF, REACT-BUNDLE and REACT-BP rules it holds. Use whenever the complaint is speed or size, even if no API is named: typing lags in a search box, a list of thousands freezes the page, clicking one row re-renders all of them, a memo that seems to do nothing, a tab switch that blanks the screen, the first load downloads an editor nobody opened, a benchmark that fails on unchanged code. Not for finding why a running screen is slow (react-perf-hunter), a review or audit (react-review), Hooks, Effects or state placement (react), forms (react-form), over-fetching or cache misses (tanstack-query), or route code splitting and route preload (tanstack-router).'
version: 1.0.1
defines: [REACT-PERF, REACT-BUNDLE, REACT-BP]
rules:
  - REACT-STATE@^1
  - TSR-SPLIT@^1
  - TSR-NAV@^1
---

# react-performance

Measure, then fix a slow render, a large bundle or a slow interaction in React
19. The rules are below; the API comes from
[react.dev](https://react.dev/reference/react); the setup and the version line
are in [React](../../docs/stack/typescript/react.md) §§ 3 and 4. The code that
applies the rules is in [examples](references/examples.md).

## Stops and hand-overs

| Case | Do |
| --- | --- |
| No measurement, and none can be taken (no harness, no recording, no running screen for `react-perf-hunter`) | Stop at step 2: say what to measure. No memoization is added (`REACT-PERF-01`). |
| `react` below 19.2 | `<Activity>` does not exist; the other rules apply. Ask before upgrading. |
| "Why is this screen slow" with no change asked, or a slowness nobody has measured | The skill `react-perf-hunter`; its measurement is the baseline of step 2. |
| Review or audit of the code | The skill `react-review`. |
| State in the wrong component, an Effect, a Hook, a ref, purity | The skill `react`; this skill measures the result. |
| A form that lags or re-renders on each keystroke | The skill `react-form`. |
| Over-fetching, refetch on focus, a request repeated per render | The skill `tanstack-query`. |
| Splitting a route, route preload, the route's pending screen | The skill `tanstack-router` (`TSR-SPLIT-*`, `TSR-NAV-07`). |
| A package to install (the compiler, a virtualizer) or a version to change | Ask first. |

## Steps

1. **Version and project rules.** Read the React version (`bun pm ls react`,
   else the lockfile) and whether the React Compiler is on: `reactCompilerPreset`,
   `babel-plugin-react-compiler` or `compiler:` in the Vite config
   (`REACT-PERF-02`). A project file with `defines:` for one of these prefixes
   (`grep -rlE "^defines:.*REACT-(PERF|BUNDLE|BP)" docs`) wins over this skill;
   say so under `Open`.
2. **Measure first.** Name the scenario (the interaction, the mount, the
   download) and record the baseline on the untouched code: a render count
   through the component's public API, a Profiler or DevTools recording, or
   the `vite build` chunk list for a bundle change (`REACT-PERF-11`,
   `REACT-PERF-13`, `REACT-PERF-14`). Without it, stop (see the table above).
3. **Diagnose before choosing the tool.**

   | Symptom in the recording | Bottleneck | Fix, cheapest first |
   | --- | --- | --- |
   | Many children render while their props did not change | unnecessary re-render | move the state down or pass children (`react`), then `memo` with stable props |
   | Few components, one with a high `actualDuration` | computation | `useMemo`, or `useDeferredValue` when typing waits for it |
   | Thousands of components, each fast | volume | render fewer (`REACT-PERF-09`) |
   | Fast render, then the browser freezes | DOM and paint | fewer nodes (`REACT-PERF-09`, `REACT-BP-23`) |
   | The click waits for the work it started | priority | a Transition (`REACT-PERF-06`, `REACT-PERF-10`) |
   | A large first download | bundle | `REACT-BUNDLE-04` to `-09` |

   A Transition or `useDeferredValue` changes what the user waits for, not the
   cost; memoization comes last.
4. **Apply the rules below.** Open the section of
   [examples](references/examples.md) that matches the change (harness, memo
   and deferred filter, virtualization, compiler, tabs and lazy, progressive
   regions, entry, tests) and follow its shape. A departure the project
   requires goes under `Open` with its reason.
5. **Tests.** The gate is a deterministic count, never a time
   (`REACT-PERF-11`). Each memoization added has a test per invalidation path
   that fails when the path is removed (`REACT-PERF-18`).
6. **Prove it.**

   | Check | Passes when |
   | --- | --- |
   | the changed test files, one by one (`bun test ./<path>.test.tsx`, or the project's runner) | exit 0 |
   | `scripts.typecheck`, else `bunx tsc --noEmit` | exit 0 |
   | the same harness on the changed code, compared from the two results files (`REACT-PERF-17`) | no render count went up; timing inside the noise reported as noise |
   | `vite build`, when imports or chunks changed | the chunk moved out of the entry and the entry shrank |

   Then update the component's `## Benchmark` section (`REACT-PERF-19`).
   Cannot run: `Not run`.

## Rules

Each rule: the kind (a project **decision**, or a **trap** that fails
silently, only with real data or only under load), the rule, and why.

### Memoization, concurrency and Activity (`REACT-PERF-01` to `-10`)

- **`REACT-PERF-01`** decision. `memo`, `useMemo` and `useCallback` enter only with a measurement that shows the cost: a Profiler or DevTools recording, a harness run, or reproducible slowness. A Context provider's `value` is the exception (`REACT-STATE-07`). Why: unmeasured memoization adds comparison cost, reading cost and stale-value bugs, usually for no gain.
- **`REACT-PERF-02`** decision. Before memoizing by hand, check whether the React Compiler is on; with it on, hand-written `memo`, `useMemo` and `useCallback` are not added for performance. Why: the compiler already memoizes components and Hooks, so a second layer is noise.
- **`REACT-PERF-03`** trap. `memo` goes on a component only with stable props: every function, object and array it receives keeps its identity across the parent's renders (`useCallback`, `useMemo`, a module constant). Why: one prop with a new identity fails the shallow comparison every time, so the `memo` costs and never skips.
- **`REACT-PERF-05`** trap. `useMemo` never holds an identity the code needs for correctness; that is `useRef` or `useState(() => ...)`. Why: React may discard the cache and recompute the value without warning.
- **`REACT-PERF-06`** trap. A state update after an `await` inside `startTransition` is wrapped in its own `startTransition`. Why: updates after the `await` are not marked as a Transition, so they run as urgent and can show the fallback the Transition was meant to avoid.
- **`REACT-PERF-07`** trap. Code inside `<Activity mode="hidden">` never relies on its Effects: they are cleaned up on hide and run again on show, while state and DOM are kept. Why: a subscription, timer or socket in an Effect stops while hidden, and data fetched in an Effect is not pre-rendered.
- **`REACT-PERF-08`** decision. `'use no memo'` is temporary: a comment beside it names the reason and what removes it. Why: it keeps the function out of the compiler for good, and nothing else records why.
- **`REACT-PERF-09`** decision. A list or table of thousands of nodes is fixed by rendering fewer (pagination, a cap with "refine the search", virtualization when continuous scrolling is required), never by memoization or a Transition alone. Why: `memo` still mounts every row on the first render, and a Transition only reorders the same work.
- **`REACT-PERF-10`** trap. The value of a text input is never set inside a Transition; it stays urgent state, and the slow part reads it through `useDeferredValue`. Why: a Transition can be interrupted and runs after urgent work, so the field lags behind the keyboard.

### Measurement (`REACT-PERF-11` to `-19`)

- **`REACT-PERF-11`** decision. The pass/fail gate of a performance change is a deterministic count: calls of a renderer the consumer passes in, or commits per scenario. Timing is reported and never fails a build. Why: the same unchanged code moved 21% and 45% in wall time between two runs while its render counts did not move.
- **`REACT-PERF-12`** decision. A timing delta inside the noise threshold (10%, or the spread between two baseline runs when larger) is reported as noise, never as a gain or a regression.
- **`REACT-PERF-13`** decision. The baseline is recorded before the code changes, with the same harness file on the same machine as the "after" run; when the harness itself changes, both runs are redone. Why: a baseline taken afterwards, or from memory, compares nothing.
- **`REACT-PERF-14`** decision. The harness drives the component only through its public API (the exported component or Hook, its props, what the user sees in the DOM) and counts renders by wrapping what the consumer passes in (`renderItem`, a row given as a prop). Why: a harness that imports internals stops compiling when the refactor moves them, and the "before" can no longer run.
- **`REACT-PERF-15`** decision. A timing claim comes from at least 5 measured iterations after 1 warmup (mount: 3, each on a fresh container), reported as the median; a percentile is named only with 20 samples or more, `p95 (= max, n=5)` below that. Why: the first run pays JIT and lazy initialization, and below 20 samples the nearest-rank p95 is the maximum.
- **`REACT-PERF-16`** decision. Every results file and published table carries its environment: date, runtime and version, DOM implementation and version ("no layout" for a simulated DOM), React version, build mode, data seed, iteration counts, machine and harness version. Why: development React, a simulated DOM and another runtime version each move every timing.
- **`REACT-PERF-17`** decision. Results are saved as a `bench-result/v1` JSON file (`schema`, `harness`, `name`, `environment`, `config`, `results[]` keyed by `case | scenario`), and the before/after comparison is computed from two such files, never from numbers copied by hand. A renamed scenario has no baseline.
- **`REACT-PERF-18`** trap. Every memoization added for performance ships with one test per invalidation path (state read outside the memoized props, a callback stabilized for consumers, a prop that exists only to invalidate), and each test fails when its path is removed. Why: a stale memo renders fewer times, so the benchmark rewards the bug.
- **`REACT-PERF-19`** decision. A performance change updates the component's README `## Benchmark` section: the reproduce commands, the environment, the before/after table, and two to four sentences that separate real deltas from noise.

### Bundle and progressive loading (`REACT-BUNDLE-*`)

- **`REACT-BUNDLE-01`** decision. A screen awaits only the data its first meaningful paint needs; secondary data starts at the same moment without `await` and is read inside its own `<Suspense>` boundary. In a routed app the critical data stays in the `loader` (`tanstack-router`). Why: one `await` over everything holds the whole screen for the slowest request.
- **`REACT-BUNDLE-02`** trap. One Suspense boundary wraps one slow source; content of a different speed never shares it. Why: the fast content waits behind the same fallback as the slow one.
- **`REACT-BUNDLE-04`** decision. A heavy component that is not on the first screen (an editor, a chart, a map, a rich-text field) loads with `lazy` inside a `<Suspense>`; a route component is split by the router, never by a hand-written `lazy`. Why: a static import ships the component with every page that merely can show it.
- **`REACT-BUNDLE-05`** decision. A module only one action uses loads with `import()` inside that action, with a pending state while it downloads. Why: a top-level import ships the library with the page that merely shows the button.
- **`REACT-BUNDLE-06`** decision. A third-party script (analytics, chat, monitoring) loads after the first paint, when idle (`requestIdleCallback`, with a `setTimeout` after `load` where it is missing), never before `createRoot().render`. Why: it competes with the app's own code on the critical path.
- **`REACT-BUNDLE-07`** trap. The argument of `import()` is a string literal; a choice between modules is a map of literal loaders, never a template string. Why: the bundler either bundles every file the pattern can match or leaves the path unresolved, which fails only in production.
- **`REACT-BUNDLE-08`** decision. A chunk is preloaded on intent (`onPointerEnter`, `onFocus`) and only for a few likely targets; links use the router's preload (`TSR-NAV-07`). Why: preloading everything is the download that splitting avoided.
- **`REACT-BUNDLE-09`** decision. A heavy third-party package whose entry pulls the whole library is imported from the subpath its documentation lists (`lodash/debounce`, not `{ debounce } from 'lodash'`). A feature's own `index.ts` is out of scope. Why: in the examples' build, the root import grew one chunk from 2.83 kB to 69.84 kB.

### Render and client practices (`REACT-BP-*`)

- **`REACT-BP-01`** decision. A component subscribes to the derived value it renders (`useMediaQuery('(max-width: 767px)')`, a selector `(s) => s.active === id`), never to the continuous value it is computed from. Why: subscribed to the width, it re-renders on every pixel of a resize; subscribed to the boolean, only when the answer flips.
- **`REACT-BP-03`** trap. A default that is an array, object or function is a module-level constant (`const NO_ITEMS: Item[] = []`), never a literal in the parameter list or a `?? []` in render. Why: a new identity on every render breaks every `memo`, Effect dependency and selector downstream.
- **`REACT-BP-06`** trap. `cache` from `react` is never used in client code; client memoization is `useMemo` under `REACT-PERF-01`, and remote data is `tanstack-query`. Why: outside Server Components `cache` returns a wrapper that calls the function every time.
- **`REACT-BP-07`** trap. Independent async work starts together (`Promise.all`, or start early and `await` late); each `await` sits where its result is first needed, after the cheap synchronous checks; a chain is kept only for a real data dependency. Why: each needless `await` adds a full round trip.
- **`REACT-BP-16`** trap. A `touchstart`, `touchmove` or `wheel` listener added with `addEventListener` that never calls `preventDefault` is `{ passive: true }`. Why: a non-passive one makes the browser wait for the handler before it scrolls. React registers its own `onTouchStart`, `onTouchMove` and `onWheel` as passive already.
- **`REACT-BP-19`** trap. A component is never declared inside another component's body. Why: it is a new type on every render, so React unmounts and remounts it, losing its state and DOM.
- **`REACT-BP-20`** decision. State only an event handler needs is read inside the handler (`store.getState()`, `queryClient.getQueryData(...)`), not subscribed to in render. Why: the subscription re-renders the component on every change it never shows.
- **`REACT-BP-23`** trap. `content-visibility: auto` on a long off-screen section always comes with `contain-intrinsic-size`; it saves paint and layout, not React nodes (`REACT-PERF-09`). Why: without the intrinsic size the skipped section measures 0 and the scrollbar jumps.

## Report

```text
react-performance write: <scope>: <n> files; react <version>; compiler <on|off>
Measured: <case | scenario> — <counter> <before> → <after>; wall <median before → after, or within noise>; files <before.json>, <after.json>
Bundle: <chunk> <kB before> → <kB after> (vite build)
Changed: <file:line> — <what> (<ID>)
Checks: <command> → <result>; Not run: <check, why>
Open: <questions; project rules that differ; files for react, tanstack-query or tanstack-router>
```
