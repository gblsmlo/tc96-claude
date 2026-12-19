---
description: "Options, state, methods and components of the form created by useForm or formOptions."
docs:
  - https://tanstack.com/form/latest/docs/framework/react/reference/functions/useForm
  - https://tanstack.com/form/latest/docs/reference/interfaces/FormOptions
  - https://tanstack.com/form/latest/docs/reference/interfaces/FormState
  - https://tanstack.com/form/latest/docs/reference/classes/FormApi
  - https://tanstack.com/form/latest/docs/framework/react/guides/submission-handling
  - https://tanstack.com/form/latest/docs/framework/react/guides/form-groups
---

# The form: useForm, its state and its methods

Scope: the form instance of `@tanstack/react-form` 1.33.6, read from its type declarations and
the docs. Lines marked "seen" were run on 1.33.6. The field side is `api-field.md`; validators
are `validation.md`. Release of each API: `project.md § 1`.

## Options

`useForm(options)` and `formOptions(options)` take the same object; `formOptions` returns it
unchanged with its types, for spreading (`rules/core-share-form-options.md`).

| Option | What it does |
| --- | --- |
| `defaultValues` | the starting values; the form's type is inferred from it (`rules/core-typed-default-values.md`) |
| `validators` | form-level validators or schemas, keyed by event (`validation.md § Where a validator runs`) |
| `validationLogic` | `revalidateLogic(...)`; required for `onDynamic` validators to run |
| `onSubmit({ value, formApi, meta })` | runs after a valid submit; `value` is the input values, not a schema's output (`rules/val-parse-on-submit.md`) |
| `onSubmitInvalid({ value, formApi, meta })` | runs when a submit is blocked by errors; the docs use it to focus the first `[aria-invalid="true"]` input |
| `onSubmitMeta` | the default `meta` passed to `onSubmit`; `form.handleSubmit(meta)` overrides it per button |
| `listeners` | `onMount`, `onSubmit`, and `onChange` / `onBlur` of every field, with `onChangeDebounceMs` / `onBlurDebounceMs` (`api-field.md § Listeners`) |
| `asyncDebounceMs`, `asyncAlways` | defaults for every async validator of the form (`validation.md § Async validators`) |
| `canSubmitWhenInvalid` | keeps `canSubmit` `true` while there are errors |
| `formId` | an id for devtools; a changed `formId` creates a new form instance |
| `defaultState` | a partial starting `FormState`, used by the server-side helpers |

## Form state

Read in render only through a subscription (`rules/state-subscribe-with-selector.md`):
`form.Subscribe selector` or `useSelector(form.store, selector)`. Inside handlers and
`onSubmit`, `form.state` / `formApi.state` is current.

| Key | Holds |
| --- | --- |
| `values` | the current values |
| `errors`, `errorMap` | the form's own errors: the `form` part of a form validator's result, keyed by event in `errorMap` |
| `fieldMeta` | the meta of each field, by name (`api-field.md § Field state`) |
| `canSubmit` | `true` before any touch or submit even if invalid (seen); after that, `true` only when valid and neither validating nor submitting |
| `isSubmitting` | `true` while `onSubmit`'s returned promise is pending (seen: `false` when `onSubmit` does not return it) |
| `isSubmitted`, `isSubmitSuccessful` | `true` once `onSubmit` returned without throwing; `false` again at the next attempt, and both `false` when it threw (seen) |
| `submissionAttempts` | how many times `handleSubmit` ran |
| `isValid`, `isFormValid`, `isFieldsValid` | no errors anywhere / on the form itself / on any field |
| `isValidating`, `isFormValidating`, `isFieldsValidating` | an async validator is running |
| `isTouched`, `isBlurred`, `isDirty`, `isPristine`, `isDefaultValue` | the field flags of `rules/state-unsaved-changes.md`, true when any field has them (`isDefaultValue`: when all fields do) |

## Methods

| Method | Does |
| --- | --- |
| `handleSubmit(meta?)` | touches every field, runs every validator, then `onSubmit` or `onSubmitInvalid`; returns a promise that rejects when `onSubmit` throws (seen) |
| `reset(values?, { keepDefaultValues? })` | back to the defaults; with `values`, those become the values and the new defaults (seen) |
| `resetField(name)` | one field's value and meta back to its default |
| `getFieldValue(name)`, `getFieldMeta(name)` | read one field |
| `setFieldValue(name, updater, opts?)` | sets a value, marks it touched and dirty, runs its listeners and `change` validators; `opts`: `dontUpdateMeta`, `dontRunListeners`, `dontValidate` |
| `setFieldMeta(name, updater)` | changes a field's meta |
| `setErrorMap({ onSubmit: { form, fields } })` | stores errors on the form and, from 1.11, on named fields (`rules/submit-server-errors.md`) |
| `validateField(name, cause)`, `validateAllFields(cause)` | run field validators for `"change"`, `"blur"`, `"submit"`… |
| `pushFieldValue`, `insertFieldValue`, `replaceFieldValue`, `removeFieldValue`, `swapFieldValues`, `moveFieldValues`, `clearFieldValues` | the array helpers of `api-field.md § Array helpers`, called from the form with the field's name |
| `deleteField(name)` | removes a value and its meta |
| `getAllErrors()` | form and field errors in one object |
| `parseValuesWithSchema(schema)`, `parseValuesWithSchemaAsync(schema)` | the issues a schema finds in the values, without storing them |

Seen on 1.33.6: a key the form schema checks but no mounted `form.Field` renders keeps its submit
error after `setFieldValue`, and `canSubmit` stays `false`; give it a field or leave it out of
the form's schema.

## Components and hooks of the form

| API | Use |
| --- | --- |
| `form.Field` | one field (`api-field.md`) |
| `form.Subscribe selector children` | re-renders only its children when the selected value changes |
| `useSelector(store, selector, { compare }?)` | subscribes a component; `store` is `form.store` or `field.store`; comparison `===` by default |
| `form.FormGroup name validators children` | a sub-form for one step of a wizard: its own validators, `group.handleSubmit()` submits only that part, `onGroupSubmit` / `onGroupSubmitInvalid` (1.33.0) |
| `useAppForm`, `form.AppField`, `form.AppForm` | the composed form of `composition.md` |
| `useField` | discouraged by the docs; use `form.Field` or a pre-bound field component |

`form.FormGroup` validators name fields relative to the group (`name`, not `step1.name`), so a
step's sub-schema is passed to the group and the whole schema to the form. With `onDynamic`, pass
the sub-schema to the group's own `validators.onDynamic`; the form's `onDynamic` does not run when
only a group is submitted (from the docs).
