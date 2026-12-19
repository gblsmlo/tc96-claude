---
description: Form symptoms mapped to the likely cause and the rule that decides.
---

# Diagnosis — symptom → likely cause → rule

A **likely** cause: the table shortens the search, it does not close the diagnosis. Confirm in the code
before reporting, and cite `file:line`.

---

## "The form re-renders too much"

**Step zero, normative: did you measure?** The Profiler before changing anything (`REACT-PERF-01`).
The order in `../../react-hook-form/references/reading-state.md § When the form renders too often` is mandatory and **does not start with memoization**.

| Symptom | Likely cause | Rule | Probe |
| --- | --- | --- | --- |
| The whole screen renders on every keystroke | `watch` with no argument at the root | `../../react-hook-form/references/rules/perf-no-root-watch.md` | 1 |
| A render per character in a simple field | `useState` mirroring the field (`REACT-PAT-01`), or `Controller` where `register` would do | `../../react-hook-form/references/rules/core-register-or-controller.md` | 9 |
| A component that only displays an error renders with the whole form | `formState` read at the top and passed as a prop | `../../react-hook-form/references/rules/state-useformstate-nested.md` | 4 |
| Autosave, analytics or logging causing renders | `watch(callback)`, deprecated — use `subscribe` | `../../react-hook-form/references/rules/perf-subscribe-for-effects.md` | 2 |
| A slow list even with `memo` on the row | node volume, not computation | `../../react-hook-form/references/reading-state.md § When the form renders too often` | — |

---

## "My field does not validate / does not submit"

| Symptom | Likely cause | Rule | Probe |
| --- | --- | --- | --- |
| `errors` does not update, but the initial value is right | `formState` accessed conditionally — the Proxy did not subscribe | `../../react-hook-form/references/rules/core-read-formstate-in-render.md` | — |
| In a child component, the state freezes after the first render | `formState` from `useFormContext` instead of `useFormState` | `../../react-hook-form/references/rules/state-useformstate-nested.md` | 4 |
| The field does not reach the submit | not registered, or a name with brackets | `../../react-hook-form/references/rules/reg-dot-notation.md` | — |
| A controlled UI field submits empty, or loses `onBlur`/focus | `field` not spread, or double registration | `../../react-hook-form/references/rules/ctrl-spread-field-first.md` · `../../react-hook-form/references/rules/core-no-double-registration.md` | 8 |
| An input switches from uncontrolled to controlled | a field outside `defaultValues`, or an `onChange` with `undefined` | `../../react-hook-form/references/rules/core-default-values.md` · `../../react-hook-form/references/rules/core-onchange-never-undefined.md` | 3 |
| A number arrives as a string on the server | missing coercion | `../../react-hook-form/references/rules/reg-coerce-dom-strings.md` | — |
| `useForm`'s `validate` never runs | there is a `resolver` — they are exclusive | `../../react-hook-form/references/rules/val-resolver-or-validate.md` | — |
| It submits twice, or in an unpredictable order | two owners: `<form action>` with `onSubmit` (`RHF-BRIDGE-01`) | `tasks.md` § 5 | 5 |
| A server error appears and disappears on the next keystroke | `setError` under revalidation | `../../react-hook-form/references/validation.md § Error lifetimes` | — |
| `isSubmitSuccessful` is wrong, or the form does not reset | an expected error thrown in the `onSubmit` (`REACT-ASYNC-09`), or a `reset` outside the Effect | `../../react-hook-form/references/rules/state-reset-after-submit.md` | 6 |
| `setValue` on mount does nothing | the subscription is not ready yet | `../../react-hook-form/references/rules/state-wait-isready.md` | — |

---

## What is **not** this skill's diagnosis

| Symptom | Go to |
| --- | --- |
| the screen goes back to the old value after saving | the cache: `tanstack-query` |
| the wizard loses the step on refresh | the step belongs to the URL: `tanstack-router` (`REACT-PAT-10`) |
| the surrounding component violates purity or the Rules of Hooks | `react-review` — `REACT-PURE-*` and `REACT-HOOK-*` take precedence (hub § 7, invariant 4) |
| a TanStack Form symptom | `../../tanstack-form/SKILL.md` Symptoms table |
| the form should not be using a form library at all | the triage in `triage.md`; if the answer is native Actions, the native path of `react-form` |

---

## Related

- `tasks.md` — the task corresponding to each cause
- `../../react-hook-form/SKILL.md` step 3 — the rule for each code shape, with its aliases
- `../../react-hook-form/references/reading-state.md` — closes most render cases
