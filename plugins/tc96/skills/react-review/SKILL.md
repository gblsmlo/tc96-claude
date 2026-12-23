---
name: react-review
description: 'Reviews, audits or debugs existing React 19 code, read-only, against the REACT-* and RHF-BRIDGE rules of the skills react, react-performance and react-form: a diff, a pull request, a feature or the whole client, or one symptom traced to its cause. Returns findings with file:line, the quoted line and the rule ID, ordered by severity, and changes nothing. Use when someone asks to review, audit or check components, hooks, Effects, forms or render performance, or asks why a React screen misbehaves: "this component renders twice", "the list shows the wrong row after deleting", "the form loses what I typed", "infinite render loop", "review this PR''s components". Not for writing or fixing the code (react, react-performance, react-form), queries and routes (tanstack-review), a slow screen that can be run and measured (react-perf-hunter), a symptom whose layer is unknown (bug-hunter) or folder placement (REACT-ARCH-*).'
version: 1.0.1
rules:
  - REACT-PURE@^1
  - REACT-CALL@^1
  - REACT-HOOK@^1
  - REACT-EFFECT@^1
  - REACT-STATE@^1
  - REACT-REF@^1
  - REACT-PAT@^1
  - REACT-UTIL@^1
  - REACT-HK@^1
  - REACT-ASYNC@^1
  - REACT-RSC@^1
  - REACT-DOM@^1
  - REACT-PERF@^1
  - REACT-BUNDLE@^1
  - REACT-BP@^1
  - REACT-FORM@^1
  - REACT-FRM@^1
  - RHF-BRIDGE@^1
  - TSQ-MUT@^1
---

# react-review

Judge React code against its rules, or trace a symptom to its cause; no file
changes. The rules are not repeated here: each ID is defined once, in the
skill that owns it, and this skill reads the line there (`KNOW-01`).

| Asked to | Mode | Output |
| --- | --- | --- |
| review, audit, check a diff, a PR, a feature or the client | review | findings and passes |
| "why does X happen", a bug report, a symptom | debug | the confirmed cause, the causes ruled out, findings |

## References

| File | Holds | Read at |
| --- | --- | --- |
| [react](../react/SKILL.md) | the rule lines of `REACT-PURE`, `CALL`, `HOOK`, `EFFECT`, `STATE`, `REF`, `PAT`, `UTIL`, `HK`, `ASYNC`, `RSC`, `DOM` | step 1 |
| [react-performance](../react-performance/SKILL.md) | `REACT-PERF`, `REACT-BUNDLE`, `REACT-BP`, and the measurement gate | step 1 |
| [react-form](../react-form/SKILL.md) | `REACT-FORM`, `REACT-FRM`, `RHF-BRIDGE` | step 1 |
| the three skills' `references/examples.md` | the shape the code is compared against, and the one a finding's fix names | steps 4 and 6 |

## Stops and hand-overs

| Case | Do |
| --- | --- |
| No file in scope imports `react` | Say so; stop. |
| `react` below 19 | Stop after step 1; report `Verdict: stopped (version)`. |
| Fix the findings | After the report: the skill that owns the ID (`react`, `react-performance`, `react-form`). |
| Query keys, mutations, loaders, search params | The skill `tanstack-review`; a copy of their data in `useState` (`REACT-PAT-03`) or a `fetch` in an Effect (`REACT-EFFECT-06`) stays here. |
| Which folder a file belongs in, imports between features | `REACT-ARCH-*` in [React feature folder](../../docs/stack/react/react-feature-folder.md); name it under `Open`. |
| A slowness claim with no measurement | Not a finding (`REACT-PERF-01`). The skill `react-perf-hunter` measures it when the app runs; else list it under `Open`. |
| A symptom whose cause may be outside the client, or that must be reproduced or fixed | The skill `bug-hunter`. What the page does at run time: `browser-inspector`. |
| No git | Scope: the files named; the read-only check: `Not run`. |

## Steps

1. **Versions and rules.** Keep `git status --short` for step 6. Read the
   installed versions (`bun pm ls react react-dom react-hook-form`, else the
   lockfile), whether the React Compiler is on (`babel-plugin-react-compiler`
   in the Vite or Babel config). Read the rule lines of the three owner skills once
   (`grep -hE '^- \*\*.(REACT|RHF)-' <the three SKILL.md>`). A project file
   with `defines:` for a `REACT-*` or `RHF-*` prefix
   (`grep -rlE "^defines:.*(REACT|RHF)-" docs`) wins; note it under `Open`.
2. **Scope.** review: the files named, else the diff
   (`git diff --name-only <base>...HEAD`, `<base>` the one named, else
   `git merge-base HEAD main`), else `src/`. Keep `.tsx` files, hooks
   (`use*.ts`), the entry point, and the Vite config. debug: start from the
   symptom's row in step 5 and widen to the components it names.
3. **Map.** For each component in scope: the state it owns, what it derives,
   its Effects and what each synchronizes with, the context it reads and
   provides, its Suspense and Error Boundaries. For each form: its submit
   owner and where its pending state comes from.
4. **Probe.** Each hit is a candidate, not a finding: confirm it against the
   rule line and its reason, and drop it if they do not hold.

   ```sh
   # Purity, calls, hooks
   grep -rnE "Date\.now\(\)|Math\.random\(\)|new Date\(\)|\.push\(|\.sort\(\)|\.splice\(|\.reverse\(\)|[A-Z][A-Za-z]+\(\{" <files>
   grep -rnE "^\s+(if|for|while).*use[A-Z]|&& use[A-Z]|\? use[A-Z]" <files>
   # Effects and state
   grep -rnE "useEffect\(|useLayoutEffect\(|useInsertionEffect\(|useEffectEvent\(|\], \[\]\)|\}, \[\]\)" <files>
   grep -rnE "useEffect\([^)]*fetch\(|set[A-Z][A-Za-z]*\([a-z]+ *[+-]|useState\(\w+\(|useState\(props\.|isLoading.*isError|createContext|value=\{\{" <files>
   # Refs and DOM
   grep -rnE "\.current\b|forwardRef|useImperativeHandle|createPortal|flushSync|useId|key=\{(i|index|idx)\}|key=\{Math\.random|key=\{useId|\{[a-z][A-Za-z.]*(length|count|Count|total) &&" <files>
   # Async, RSC, entry point
   grep -rnE "lazy\(|<Suspense|ErrorBoundary|use\(|startTransition|useTransition|'use client'|'use server'|cache\(|experimental_" <files>
   grep -rnE "createRoot|hydrateRoot|renderToString|renderToStaticMarkup|renderTo(Pipeable|Readable)Stream|StrictMode|suppressHydrationWarning|typeof window|preload\(|preconnect\(" <files>
   # Performance and bundle
   grep -rnE "memo\(|useMemo\(|useCallback\(|'use no memo'|useDeferredValue|<Activity|import\(|from 'lodash'|addEventListener\('(touchstart|touchmove|wheel)'|content-visibility|= \[\]\)|\?\? \[\]" <files>
   # Forms
   grep -rnE "<form|action=\{|useActionState|useFormStatus|useOptimistic|useForm\(|handleSubmit|defaultValues|isSubmitting|mutateAsync|form\.reset\(|\.reset\(" <files>
   ```

   Then read what no command catches:
   - a state that could be computed from props or other state (`REACT-PAT-01`);
   - state held higher, or in more places, than its readers need (`REACT-PAT-02`);
   - an Effect with no external system to synchronize with (`REACT-EFFECT-05`);
   - a setup with no cleanup that undoes it (`REACT-EFFECT-01`);
   - a reactive value the Effect reads and its dependency array leaves out (`REACT-EFFECT-02`);
   - a Suspense boundary over data with no Error Boundary around it (`REACT-ASYNC-08`);
   - a component declared inside another component's body (`REACT-BP-19`);
   - a Server Function that does not authenticate, validate and authorize itself (`REACT-RSC-06`).
5. **Debug: from the symptom to the cause.** Check the causes in order; each
   is confirmed by the code read in step 3, or ruled out with what was read.

   | Symptom | Causes, most likely first |
   | --- | --- |
   | Things run twice in development | a missing cleanup (`REACT-EFFECT-01`); a side effect in render, a reducer or an updater (`REACT-PURE-02`); expected `<StrictMode>` behavior, never removed (`REACT-DOM-06`) |
   | Infinite render loop, or "Maximum update depth exceeded" | state set from an Effect that derives it (`REACT-PAT-01`); a dependency left out or rebuilt each render (`REACT-EFFECT-02`); an Effect Event in the dependencies (`REACT-EFFECT-08`); an unstable `subscribe` (`REACT-UTIL-04`); a `?? []` default in render (`REACT-BP-03`) |
   | A value on screen is stale or one click behind | the updater form missing (`REACT-STATE-01`); a value shown from a ref (`REACT-REF-02`); a callback prop read stale after an `await` (`REACT-HK-02`) |
   | The wrong row keeps state after a delete or reorder; inputs lose focus | an index or random `key` (`REACT-PAT-11`); a component declared inside another (`REACT-BP-19`) |
   | Data from the previous item after switching | state not reset by identity (`REACT-HK-03`); a copy of remote data in `useState` (`REACT-PAT-03`); `fetch` in an Effect without a cache (`REACT-EFFECT-06`) |
   | "Rendered more hooks than during the previous render" | a hook after an early return or in a condition (`REACT-HOOK-01`) |
   | A screen flashes a fallback, or the whole page goes blank | an update that suspends outside `startTransition` (`REACT-ASYNC-10`); one boundary at the root only (`REACT-ASYNC-01`, `REACT-PAT-06`); no Error Boundary over data (`REACT-ASYNC-08`); a `lazy` inside a component (`REACT-ASYNC-04`) |
   | An error screen with no way out | no retry that clears the failed read (`REACT-ASYNC-11`); an expected failure thrown to the boundary (`REACT-ASYNC-09`) |
   | A stray `0` on screen | a number on the left of `&&` (`REACT-PAT-12`) |
   | Hydration mismatch warning | a render that branches on `typeof window` or the clock (`REACT-DOM-03`, `REACT-PURE-01`); `createRoot` over server HTML (`REACT-DOM-01`) |
   | Typing is slow | the input's value set in a Transition (`REACT-PERF-10`); a large list rendered in full (`REACT-PERF-09`); a whole context re-rendering per keystroke (`REACT-STATE-08`, `REACT-STATE-07`); `memo` broken by an unstable prop (`REACT-PERF-03`) |
   | Re-renders with nothing changed | a context `value` built in render (`REACT-STATE-07`); subscribed to a continuous value (`REACT-BP-01`); a default literal in props (`REACT-BP-03`) |
   | A large bundle, a slow first screen | a heavy component not lazy (`REACT-BUNDLE-04`); a whole-library import (`REACT-BUNDLE-09`); a non-literal `import()` (`REACT-BUNDLE-07`); the screen awaits secondary data (`REACT-BUNDLE-01`) |
   | The form loses what was typed after an error | the automatic reset ran on failure (`REACT-FRM-04`); an expected failure thrown instead of returned (`REACT-FORM-03`) |
   | The form submits twice, or not at all | two submit owners (`RHF-BRIDGE-01`); a dispatch outside `startTransition` (`REACT-FORM-04`); a field without `name` (`REACT-FORM-02`) |
   | The saving indicator is wrong | `useFormStatus` in the component that renders the `<form>` (`REACT-FORM-05`); `isSubmitting` read with a mutation (`RHF-BRIDGE-05`) |
   | An edit form shows empty fields, or overwrites what the user typed | remote data through `defaultValues` (`RHF-BRIDGE-03`) |

   React DevTools show each component's props, state and why it rendered;
   when the user can open them, ask for what they show before guessing.
6. **Confirm, order and prove it.** Severity, then file and line:
   - **high**: a Server Function that trusts its caller, data that crosses
     to the client unfiltered, a request repeated or lost
     (`REACT-RSC-06`, `REACT-RSC-09`, `REACT-RSC-08`, `RHF-BRIDGE-01`);
   - **medium**: a wrong or stale value on screen with no error, lost user
     input, a screen that cannot recover;
   - **low**: extra renders or bytes with a measurement, a decision not
     followed.

   | Check | Passes when |
   | --- | --- |
   | every finding has `file:line`, the quoted line, an ID, its rule line read | none without them |
   | a performance finding names its measurement (`REACT-PERF-01`) | none without it |
   | every file of step 2 is in `Findings` or `Pass` | none missing |
   | debug: the cause is confirmed by a quoted line, the others listed as ruled out | yes |
   | `git status --short` at step 1 and now | the same |

## How to write a finding

```text
medium — `REACT-PAT-01` — src/features/cart/cart-summary.tsx:12 — `useEffect(() => setTotal(items.reduce(sum, 0)), [items])`
The total is one render behind the items and renders twice per change.
Fix (react): const total = items.reduce(sum, 0) in render; remove the state and the Effect.
```

## Report

```text
react-review <review|debug>: <scope>: <n> files; react <version>, compiler <on|off>
Symptom: <as reported>; Cause: <ID> — <file:line>; Ruled out: <IDs>   # debug
Findings: <severity> — <ID> — <file:line> — `<line>` — <what breaks> — Fix (<skill>): <change>
Pass: <file>
Checks: probes <hits> → <confirmed>; read-only <same | not run>
Open: <questions; project rules that differ; files for tanstack-review or REACT-ARCH>
Verdict: <changes needed (<n> high, <n> medium, <n> low) | pass | stopped (<why>)>
```
