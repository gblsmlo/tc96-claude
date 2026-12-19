---
description: "When each validator runs and what it returns, Standard Schema with Zod, async and dynamic validation."
docs:
  - https://tanstack.com/form/latest/docs/framework/react/guides/validation
  - https://tanstack.com/form/latest/docs/framework/react/guides/dynamic-validation
  - https://tanstack.com/form/latest/docs/framework/react/guides/custom-errors
  - https://tanstack.com/form/latest/docs/reference/interfaces/FormValidators
  - https://tanstack.com/form/latest/docs/reference/interfaces/FieldValidators
  - https://standardschema.dev
---

# Validation

Scope: when TanStack Form 1.33.6 runs a validator, what a validator returns, where its errors
land, and how a Zod schema is used as one. Lines marked "seen" were run on 1.33.6 with zod 4.6.7.
The Zod side of a schema (its API, messages, refinements) is the `zod` skill's; this file only
points to it.

## Where a validator runs

The same keys exist in the form's `validators` and in a field's `validators`.

| Key | Runs |
| --- | --- |
| `onMount` | once, when the form or field mounts |
| `onChange`, `onChangeAsync` | after each change (for a form validator: a change of any field) |
| `onBlur`, `onBlurAsync` | after `handleBlur` |
| `onSubmit`, `onSubmitAsync` | on `handleSubmit` only |
| `onDynamic`, `onDynamicAsync` | as `validationLogic` decides; never without it (§ Dynamic validation) |

`onChange`, `onBlur` and `onSubmit` validators, sync and async, all run on `handleSubmit`; any
error blocks `onSubmit`. Seen: an `onSubmit` error on a field is cleared by the next change of
that field without re-checking it. Choosing the key: `rules/val-timing.md`.

## What a validator returns

- A function validator gets `{ value, fieldApi }` (field) or `{ value, formApi }` (form); an async
  one also gets `signal`, an `AbortSignal`.
- Any truthy return is an error, of any type (string, number, object, array); a falsy return
  (`undefined`, `null`, `false`) means valid. `errors` and `errorMap` are typed from the returns.
- A form validator returns a form error, or `{ form?, fields }` where `fields` maps field names
  (`"details.email"`, `"socials[0].url"`) to errors; `null` when valid.
- `field.state.meta.errors` merges every event; `errorMap.onChange` and the others keep them
  apart. With `disableErrorFlat` on the field, read each event from `errorMap`.

Seen: a field validator and a form validator reporting on the same field for the same event show
only the field's error.

## Standard Schema

A Standard Schema (zod 3.24 or later, Zod 4, Valibot, ArkType, Effect Schema, Yup 1.7) can stand
wherever a validator function stands, on the form or on a field (`rules/val-one-schema.md`).

| Fact | Seen on 1.33.6 |
| --- | --- |
| A form-level schema routes each issue to the field its `path` names | `["email"]` → `email`; `["lines", 0, "sku"]` → `lines[0].sku`; a list-level issue → `lines` |
| Field errors from a schema are issue objects | `{ code, path, message, … }`, so render `message` (`rules/field-error-display.md`) |
| The form's `errorMap.onChange` from a schema is keyed by field name | `{ email: [issue], age: [issue] }` |
| A schema at form level validates every field on any change | errors appear on untouched fields |
| The schema's output is not kept | `onSubmit` gets the input values (`rules/val-parse-on-submit.md`) |
| The schema's input type must accept the form's values | which mismatches the compiler catches: `rules/core-typed-default-values.md` § Notes |

`fieldApi.parseValueWithSchema(schema)` and `formApi.parseValuesWithSchema(schema)` return the
issues without storing them, for a validator function that mixes a schema with other code.

Zod pointers, one hop each:

| Need | Zod reference |
| --- | --- |
| which Zod API a file uses | `../../zod/references/project.md § 1` |
| message text and the `error` param | `../../zod/references/rules/error-custom-messages.md` |
| a check across fields, landing on one field | `../../zod/references/rules/refine-cross-field.md` |
| an async refine | `../../zod/references/rules/parse-async-schemas.md` |
| `z.input` and `z.output` | `../../zod/references/rules/parse-infer-types.md` |
| numbers and booleans from text inputs | `../../zod/references/rules/schema-coercion-pitfalls.md` |
| what an issue holds, by code | `../../zod/references/errors.md § Issue codes: what triggers them` |

## Async validators

- The sync validator of an event runs first; its async pair runs only when it passed, unless
  `asyncAlways: true`.
- Debounce: `<event>AsyncDebounceMs` on the validator wins over the field's `asyncDebounceMs`,
  which wins over the form's.
What the debounce and the `signal` do in practice, as run on 1.33.6, and the rule:
`rules/val-async-debounce.md`.

## Dynamic validation

`validationLogic: revalidateLogic({ mode, modeAfterSubmission })` (1.17) decides when `onDynamic`
validators run:

| Option | Values | Default |
| --- | --- | --- |
| `mode` (before the first submit) | `"change"`, `"blur"`, `"submit"` | `"submit"` |
| `modeAfterSubmission` | `"change"`, `"blur"`, `"submit"` | `"change"` |

Errors appear in `errorMap.onDynamic` and in `errors`. What happens without `validationLogic`:
`rules/val-timing.md`. A `form.FormGroup` takes its own `validators.onDynamic`
(`api-form.md § Components and hooks of the form`).

## Blocking the submit

When `canSubmit` is `true` or `false`: `api-form.md § Form state`. The docs block a submit
before any change with `!canSubmit || isPristine`; the button markup is
`rules/submit-handle-submit.md`.
