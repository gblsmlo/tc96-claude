---
description: "Props, state, meta and methods of form.Field, the array helpers, listeners and linked fields."
docs:
  - https://tanstack.com/form/latest/docs/framework/react/guides/basic-concepts
  - https://tanstack.com/form/latest/docs/reference/classes/FieldApi
  - https://tanstack.com/form/latest/docs/reference/interfaces/FieldOptions
  - https://tanstack.com/form/latest/docs/framework/react/guides/arrays
  - https://tanstack.com/form/latest/docs/framework/react/guides/listeners
  - https://tanstack.com/form/latest/docs/framework/react/guides/custom-errors
---

# The field: form.Field, its state and its methods

Scope: one field of `@tanstack/react-form` 1.33.6, read from its type declarations and the docs.
Lines marked "seen" were run on 1.33.6. The form side is `api-form.md`.

## form.Field props

| Prop | What it does |
| --- | --- |
| `name` | the path of the value: `"email"`, `"address.city"`, `` `lines[${i}].qty` ``; type-checked against `defaultValues` |
| `children` | a render function `(field) => ReactNode`, re-run when this field's value or meta changes |
| `validators` | field validators keyed by event, plus `onChangeListenTo` / `onBlurListenTo` (`validation.md`) |
| `listeners` | side effects on this field's events (§ Listeners) |
| `mode="array"` | makes the field an array field (§ Array helpers) |
| `asyncDebounceMs`, `asyncAlways` | defaults for this field's async validators |
| `defaultValue` | a field-level default; from 1.32 it takes priority over the form's default for this field |
| `disableErrorFlat` | keeps `errors` from merging every event; read each event from `errorMap` |

The docs pass `children` as a prop in some examples; ESLint's `react/no-children-prop` needs
`allowFunctions: true` for that form.

## Field state

`field.state` inside the render function, or `useSelector(field.store, selector)` in a field
component reached through context (`composition.md § Pre-bound field components`).

| Key | Holds |
| --- | --- |
| `value` | the current value, typed from `defaultValues` |
| `meta.errors` | every current error of the field, flattened across events; each entry has the type its validator returned (a string, or a schema issue object with `message`) |
| `meta.errorMap` | the errors by event: `onChange`, `onBlur`, `onSubmit`, `onMount`, `onDynamic`… |
| `meta.isValid` | no errors |
| `meta.isValidating` | an async validator is running |
| `meta.isTouched`, `meta.isBlurred`, `meta.isDirty`, `meta.isPristine`, `meta.isDefaultValue` | the flags of `rules/state-unsaved-changes.md` |

Which errors a form-level validator or schema puts on a field, and which one wins when the field
has its own: `validation.md § What a validator returns` and `validation.md § Standard Schema`.

## Methods

| Method | Does |
| --- | --- |
| `handleChange(value)` | sets the value (same function as `setValue`), marks it touched and dirty, runs `change` validators and `onChange` listeners |
| `handleBlur()` | marks it touched and blurred, runs `blur` validators and `onBlur` listeners |
| `setValue(updater, opts?)` | as `handleChange`, with `dontValidate` / `dontRunListeners` options |
| `setMeta(updater)` | changes this field's meta |
| `validate(cause)` | runs this field's validators for `"change"`, `"blur"`, `"submit"`… |
| `setErrorMap(map)` | merges errors into `meta.errorMap` |
| `parseValueWithSchema(schema)`, `parseValueWithSchemaAsync(schema)` | the issues a schema finds in this value, without storing them (1.5) |
| `form` | the form instance, for `fieldApi.form.getFieldValue("other")` |
| `name`, `store` | the field's path and its state store |

## Array helpers

On a field with `mode="array"` (`rules/array-field-helpers.md`):

| Method | Does |
| --- | --- |
| `pushValue(item)` | appends |
| `insertValue(index, item)` | inserts, shifting the rest right |
| `replaceValue(index, item)` | replaces one item |
| `removeValue(index)` | removes one item |
| `swapValues(a, b)` | swaps two items |
| `moveValue(from, to)` | moves one item |
| `clearValues()` | empties the array |

Seen on 1.33.6: on `[{ sku: "a" }]`, `pushValue(b)`, `insertValue(0, z)`, `removeValue(1)`,
`swapValues(0, 1)`, `moveValue(0, 1)` leave `[z, b]`. Item fields are named
`` `lines[${i}].sku` ``. What the array field re-renders for: `rules/array-field-helpers.md`.

## Listeners

| Listener | Runs |
| --- | --- |
| `onChange({ value, fieldApi })` | after each change of this field |
| `onBlur({ value, fieldApi })` | after `handleBlur` |
| `onMount`, `onUnmount` | when the field mounts or unmounts |
| `onSubmit` | on a valid submit, before `onSubmit` of the form |
| `onChangeDebounceMs`, `onBlurDebounceMs` | debounce the two listeners (1.4) |

Form-level `listeners` (1.7) take `onMount` and `onSubmit` with `{ formApi }`, and `onChange` /
`onBlur` with `{ formApi, fieldApi }` for whichever field fired. What to do in a listener and what
not: `rules/state-listeners-for-side-effects.md`.

## Linked fields

`validators.onChangeListenTo: ["password"]` re-runs this field's `onChange` and `onChangeAsync`
validators when `password` changes; `onBlurListenTo` links this field's `onBlur` and
`onBlurAsync` validators the same way (`rules/field-linked-fields.md`).
