---
description: Which read of form values and state re-renders what, and the order to follow when a form renders too often.
docs:
  - https://react-hook-form.com/docs/useform/formstate
  - https://react-hook-form.com/docs/useform/watch
  - https://react-hook-form.com/docs/usewatch
  - https://react-hook-form.com/docs/useformstate
  - https://react-hook-form.com/docs/useform/subscribe
  - https://react-hook-form.com/docs/useform/getvalues
---

# Reading values and state

Scope: which read re-renders which component in react-hook-form 7.x, and the
order to follow when a form renders too often. The values live outside React
state, so a read is a subscription with a cost, never a free access.

## The subscription is created by the read

`formState` is a Proxy. A component re-renders for a property only when it
read that property during its own render. A property read only inside a
handler, an effect or behind `&&`, `||`, `?:` or `if` is not subscribed and
stays stale (`rules/core-read-formstate-in-render.md`). Under
`FormProvider` the read must happen in the component that renders the
value (`rules/state-useformstate-nested.md`).

`formState` updates are batched: an effect that reads a property of the
whole object lists the whole object (`rules/state-effect-deps-formstate.md`).

## Which read to use

The first column is what the value is for; the first yes wins.

| The value is for | API | Who re-renders | Rule |
| --- | --- | --- | --- |
| the submit only | nothing: `handleSubmit` passes the validated values | nobody | — |
| a check inside a handler | `getValues(name?)` | nobody | `rules/perf-getvalues-in-handlers.md` |
| a side effect with no UI (autosave, analytics) | `subscribe({ name, formState: { values: true }, callback })` in an effect | nobody | `rules/perf-subscribe-for-effects.md` |
| rendering something that depends on a value | `useWatch({ control, name })`, or `<Watch>` (7.65.0) in JSX | only the calling component | `rules/perf-no-root-watch.md` |
| rendering a value derived from fields | `useWatch({ control, name, compute })` (7.61.0) | the caller, only when the computed result changes (deep compare) | — |
| rendering error, dirty or submitting state in a child | `useFormState({ control, name })`, or `<FormState>` | only the calling component | `rules/state-useformstate-nested.md` |
| rendering state in the component that called `useForm` | destructure `formState` at the top | that component | `rules/core-read-formstate-in-render.md` |
| the whole form at the root of a small form | `watch()` | the component that called `useForm` | `rules/perf-no-root-watch.md` |

| Detail | `watch` | `useWatch` | `useFormState` | `subscribe` |
| --- | --- | --- | --- | --- |
| first render without a default | `undefined` (runs before `register`) | the `useForm` default, else `defaultValue` | current state | — |
| inline default vs `defaultValues` | `defaultValues` wins | `defaultValues` wins | — | — |
| `exact` default | — | `false` (7.20.0) | `false` (7.20.0) | `false` (7.81.0) |
| `disabled` (stops the subscription) | — | 7.13.0 | 7.13.0 | — |
| result in a `useEffect` dependency list | never (`rules/perf-watch-not-in-deps.md`) | never | the whole object | — |
| callback form | `watch(callback)` is deprecated; use `subscribe` | — | — | the API |

`exact: false` fires for related paths: a subscription to `items` fires when
`items.0.name` changes. Since 7.81.0, `exact: true` fires for the field and
its ancestors, not for nested children. `Controller` and `useController`
default to `exact: true`.

A `setValue` that runs before a `useWatch` subscription exists is lost; a
child that writes on mount waits for `isReady` (`rules/state-wait-isready.md`).

Under the React Compiler, `watch` keeps one reference across renders and its
result can be memoized stale; read with `useWatch`, or mark the component
`"use no memo"`.

## subscribe

Since 7.55.0. `formState` keys: `values`, `isDirty`, `dirtyFields`,
`touchedFields`, `isValid`, `errors`, `validatingFields`, `isValidating`.
Without `values: true` the callback does not fire on value changes. The
callback receives the form state plus `values`, `name` (the field that
changed) and `type` (`"change"`, `"blur"`). It returns the unsubscribe
function, which the effect returns (`rules/state-subscribe-cleanup.md`).
`createFormControl().subscribe` does the same outside a component.

## When the form renders too often

Follow the order; a later step only after the earlier ones are done.

| Order | Check | Do |
| --- | --- | --- |
| 0 | Was the render measured? (React DevTools Profiler, "Highlight updates"; a healthy form does not flash while typing) | No measurement: stop and measure. |
| 1 | A `useState` that mirrors a field value | Remove it; read the value as the table above says. |
| 2 | `watch()` or `watch(name)` in a large component | `useWatch` in the smallest component that needs it; `compute` when only a derived value matters (`rules/perf-no-root-watch.md`). |
| 3 | `formState` read at the top and passed down as props | Each consumer reads its own with `useFormState` (`rules/state-useformstate-nested.md`). |
| 4 | `Controller` on an element that forwards `ref` | `register` (`rules/core-register-or-controller.md`). |
| 5 | `trigger([...])` or `trigger()` in a typing handler | One name, or move it to a step change (`rules/val-trigger-scope.md`). |
| 6 | A long `useFieldArray` list | The cost is DOM nodes: paginate or virtualize. A virtualized row that remounts loses its value unless it reads it back (`FormProvider` in the rows, or `Controller` with `getValues()`). |
| 7 | Only now | `memo` on the row or field component, with stable props; then measure again. |

`@hookform/devtools` under `FormProvider` can be the slow part itself: remove
it before measuring.
