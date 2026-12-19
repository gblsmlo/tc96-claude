---
description: register, Controller and useController, FormProvider, useFieldArray, unregister and resetField, with the version each arrived in.
docs:
  - https://react-hook-form.com/docs/useform/register
  - https://react-hook-form.com/docs/usecontroller
  - https://react-hook-form.com/docs/usecontroller/controller
  - https://react-hook-form.com/docs/useformcontext
  - https://react-hook-form.com/docs/usefieldarray
  - https://react-hook-form.com/docs/useform/unregister
  - https://react-hook-form.com/docs/useform/resetfield
---

# Fields: register, Controller, context and field arrays

Scope: how a field joins a react-hook-form 7.x form, checked against the
7.93.0 types and the API pages. Which of `register` and `Controller` a field
needs: `rules/core-register-or-controller.md`.

## register

`register(name, options)` returns `{ name, ref, onChange, onBlur }`, plus
`required`, `min`, `max`, `minLength`, `maxLength`, `pattern` when
`progressive` is on (7.21.0), and `disabled` when the option is set. The
value lives in the DOM node; typing re-renders nothing.

| Option | Since | Note |
| --- | --- | --- |
| `required`, `min`, `max`, `minLength`, `maxLength`, `pattern` | | a value or `{ value, message }`; a `pattern` with the `g` flag keeps `lastIndex` between calls |
| `validate` | form values as 2nd argument 7.42.0 | a function or an object of named functions; returns `true`/`undefined` (valid), a string (the message) or `false` |
| `valueAsNumber` | | number inputs only; empty or bad input gives `NaN` |
| `valueAsDate` | | bad input gives `Invalid Date` |
| `setValueAs` | | text inputs only; ignored when a `valueAs*` option is `true`; runs on an empty value too |
| `disabled` | 7.13.0 | the value becomes `undefined` and built-in rules are skipped (`rules/reg-disabled-vs-readonly.md`) |
| `deps` | 7.14.0 | when this field validates on change or blur, the named fields validate too, with or without a resolver; a manual `trigger()` does not follow `deps` |
| `onChange`, `onBlur` | 7.16.0 | extra handlers called after the library's |
| `value` | 7.8.0 | sets the value at registration |
| `shouldUnregister` | | field-level version of the `useForm` option (`rules/state-field-shouldunregister.md`) |

None of the `valueAs*` options transforms `defaultValues`.

Names: a path into the values object in dot notation (`items.0.name`),
unique except for native radios and checkboxes that share one. Rules:
`rules/reg-dot-notation.md`, `rules/reg-reserved-names.md`. Calling
`register` again on a name merges the options (`rules/reg-remove-rule-with-false.md`).
A name that changes each render re-registers as a new field.

## Controller and useController

`<Controller name control rules render>` and `useController({ ... })` are one
mechanism: the component form for inline JSX, the hook for a reusable field
component (`rules/ctrl-one-usecontroller.md`).

| Prop | Default | Since | Note |
| --- | --- | --- | --- |
| `name` | — | | `FieldPath<T>`; reactive |
| `control` | — | | optional under `FormProvider` (`rules/ctx-control-prop-for-reusable.md`) |
| `rules` | — | | the `register` rules without `valueAsNumber`, `valueAsDate`, `setValueAs`, `disabled` |
| `defaultValue` | — | | read once at registration; never `undefined`; skip it when `useForm` has `defaultValues` |
| `shouldUnregister` | `false` | | also removes the field's default on unmount |
| `disabled` | `false` | 7.46.0 | the value is left out of the submit |
| `exact` | `true` | 7.68.0 | unlike `useWatch`, `useFormState` and `subscribe`, which default to `false` |

| `field` member | Role |
| --- | --- |
| `value` | current value |
| `onChange(eventOrValue)` | sends the value; never `undefined` (`rules/core-onchange-never-undefined.md`) |
| `onBlur()` | marks touched; drives `mode: "onBlur"` and `"onTouched"` |
| `ref` | lets the form focus the field; accepts any object with `focus()` (`rules/ctrl-ref-reaches-element.md`) |
| `name`, `disabled` | identity and disabled state |

`fieldState` holds `invalid`, `isTouched`, `isDirty`, `isValidating` and
`error` for that field only. `useController` also returns `formState`.

## FormProvider and useFormContext

`<FormProvider {...methods}>` puts the `useForm` return in context;
`useFormContext<T>()` reads it in a descendant. It is Context: every consumer
re-renders when the provided object changes. State under it is read with
`useFormState` (`rules/state-useformstate-nested.md`). Typing:
`rules/ctx-generic-usecontext.md`, `rules/ctx-control-prop-for-reusable.md`.

## useFieldArray

| Prop | Since | Note |
| --- | --- | --- |
| `name` | | required; never dynamic (`rules/array-one-hook-per-name.md`) |
| `control` | | optional under `FormProvider` |
| `rules` | 7.34.0 | `required`, `minLength`, `maxLength`, `validate` on the whole array; the error lands in `errors.<name>.root` |
| `shouldUnregister` | | not supported (`rules/array-no-shouldunregister.md`) |
| `keyName` | | default `"id"`; removed in v8 |
| `disabled` | 7.79.0 | disables the array; each `fields` entry mirrors it but it is not passed to the inputs for you |

| Return | Signature | Since |
| --- | --- | --- |
| `fields` | entries with a generated `id` (`rules/array-key-field-id.md`) | |
| `append`, `prepend` | `(entry \| entry[], { shouldFocus, focusIndex, focusName })` | |
| `insert` | `(index, entry \| entry[], focusOptions)` | |
| `update` | `(index, entry)`: remounts the row | 7.11.0 |
| `replace` | `(entries)` | 7.15.0 |
| `remove` | `(index? \| index[])`; no argument removes all | |
| `swap`, `move` | `(from, to)` | |

Entries are objects with every field filled (`rules/array-object-entries.md`,
`rules/array-complete-entries.md`); one action per handler
(`rules/array-no-stacked-actions.md`).

## unregister and resetField

| | `unregister(names, options)` | `resetField(name, options)` |
| --- | --- | --- |
| The field stays registered | no: value, reference and built-in rules go | yes |
| Effect | the value leaves the submit | back to its default (or `options.defaultValue`); `isDirty` and `isValid` recomputed |
| Options | `keepValue`, `keepError`, `keepDirty`, `keepTouched`, `keepIsValid`, `keepDefaultValue`, `keepIsValidating` | `keepError`, `keepDirty`, `keepTouched`, `defaultValue` |
| Schema validation | unchanged: the resolver still runs on the whole object | unchanged |

An input still mounted with `register` registers again on the next render;
unmount it before `unregister`. Use: `rules/state-unregister-hidden-field.md`.
