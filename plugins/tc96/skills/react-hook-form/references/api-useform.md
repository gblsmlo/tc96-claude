---
description: useForm options and methods, handleSubmit outcomes and formState, with versions.
docs:
  - https://react-hook-form.com/docs/useform
  - https://react-hook-form.com/docs/useform/formstate
  - https://react-hook-form.com/docs/useform/reset
  - https://react-hook-form.com/docs/useform/setvalue
  - https://react-hook-form.com/docs/useform/handlesubmit
  - https://react-hook-form.com/docs/createFormControl
---

# useForm: options, methods and formState

Scope: the `useForm` surface of react-hook-form 7.x, checked against the
7.93.0 type definitions and the API pages. "Since" is the first 7.x release
with the member; blank means 7.0. How a field joins the form is in
`api-fields.md`; which read re-renders what is in `reading-state.md`.

## Packages

| Package | Holds |
| --- | --- |
| `react-hook-form` | `useForm`, `useController` / `Controller`, `useFormContext` / `FormProvider`, `useWatch` / `Watch`, `useFormState` / `FormState`, `useFieldArray`, `createFormControl`, `<Form>` (beta), the types |
| `@hookform/resolvers` | `zodResolver` from `@hookform/resolvers/zod`, and adapters for other validators; the Zod side is in `validation.md` § zodResolver |
| `@hookform/error-message` | `<ErrorMessage>`, optional display helper |
| `@hookform/devtools` | a development panel; the docs warn it can slow a form under `FormProvider` |

## Options

| Option | Default | Since | What it does |
| --- | --- | --- | --- |
| `defaultValues` | — | | The form's shape and the base of `isDirty`, `dirtyFields` and `reset()`. Cached; changed only by `reset`. Accepts an `async` function (runs once on mount; `formState.isLoading` while pending). Never `undefined` for a field (`rules/core-default-values.md`). Included in the submitted values. |
| `values` | — | 7.41.0 | Values from outside (server, store). Deep-compared; a change resets the form to them, per `resetOptions`. Overrides `defaultValues` unless `keepDefaultValues` (`rules/remote-values-option.md`). |
| `resetOptions` | — | 7.41.0 | The `reset` keep-options applied when `values` or async `defaultValues` update. |
| `errors` | — | 7.49.0 | Errors from outside; the object must keep its reference (`rules/err-stable-errors-option.md`). |
| `resolver` | — | | Validates with a schema; built-in `register` rules then do not run (`rules/val-no-rules-with-resolver.md`). |
| `context` | — | | A mutable object passed as the resolver's second argument. |
| `validate` | — | 7.72.0 | Form-level validation; does not run when `resolver` is set (`rules/val-resolver-or-validate.md`). A string result lands in `formState.errors.form`. |
| `mode` | `"onSubmit"` | reactive since 7.56.0 | When to validate before the first submit: `onSubmit`, `onBlur`, `onChange`, `onTouched`, `all` (`rules/val-mode.md`). |
| `reValidateMode` | `"onChange"` | reactive since 7.56.0 | When to validate after a submit: `onChange`, `onBlur`, `onSubmit`. |
| `criteriaMode` | `"firstError"` | | `"all"` collects every error of a field in `errors.<field>.types`. |
| `delayError` | — | 7.12.0 | Delays showing an error by N ms; a fixed value clears it at once. |
| `shouldFocusError` | `true` | | Focuses the first field with an error on submit, in registration order; needs `ref` on a DOM element. |
| `shouldUnregister` | `false` | | `true`: an unmounted field loses its value. Overrides field-level settings. With `false`, unmounted fields are not validated by built-in rules. |
| `shouldUseNativeValidation` | `false` | 7.9.0 | Reports errors through the Constraint Validation API (`rules/val-native-validation.md`). |
| `progressive` | `false` | 7.44.0 | `register` also returns `required`, `min`, `max`, `minLength`, `maxLength`, `pattern` as attributes. |
| `disabled` | `false` | 7.48.0 | Disables the whole form and its inputs; read back in `formState.disabled`. |
| `formControl` | — | 7.55.0 | A control created outside React by `createFormControl`. |

## Methods

| Intent | Method | Since | Note |
| --- | --- | --- | --- |
| Connect fields | `register`, `unregister`, `control` | | `api-fields.md` |
| Submit | `handleSubmit(onValid, onInvalid?)` | | below |
| Read values | `getValues`, `watch` | | `reading-state.md` |
| Read errors without subscribing | `getErrors(path?)` | 7.86.0 | read-only; change errors with `setError` / `clearErrors` |
| Read one field's state | `getFieldState(name, formState?)` | 7.25.0 | `rules/state-getfieldstate-subscribed.md` |
| React without rendering | `subscribe({ name, formState, callback, exact })` | 7.55.0 | `exact` since 7.81.0; returns the unsubscribe function |
| Write one field | `setValue(name, value, { shouldValidate, shouldDirty, shouldTouch, delayError })` | `shouldTouch` 7.8.0, `delayError` 7.82.0 | only sets the value unless an option says more; never during render |
| Write several fields | `setValues(values, options)` | 7.74.0 | one re-render instead of one per `setValue` |
| Reset | `reset(values?, keepOptions?)`, `resetField(name, options?)` | callback form of `values` 7.36.0 | `reset(x)` makes `x` the new `defaultValues` unless `keepDefaultValues` |
| Move the dirty baseline | `resetDefaultValues(values, { keepDirty, keepIsValid })` | 7.77.0 | recomputes `isDirty` against new defaults, values untouched |
| Errors | `setError(name, error, { shouldFocus })`, `clearErrors(name?)` | | lifetimes in `validation.md` § Error lifetimes |
| Validate on demand | `trigger(name?, { shouldFocus, shouldTouch })` | `shouldFocus` 7.7.0, `shouldTouch` 7.87.0 | resolves to `boolean`; always `await` it (`rules/val-trigger-scope.md`) |
| Focus | `setFocus(name, { shouldSelect })` | | needs `ref` on a focusable element |

`reset` keep-options: `keepErrors`, `keepDirty`, `keepDirtyValues` (7.31.0,
needs `dirtyFields` subscribed), `keepValues`, `keepDefaultValues`,
`keepIsSubmitted`, `keepIsSubmitSuccessful` (7.47.0), `keepTouched`,
`keepIsValidating` (7.51.0), `keepIsValid`, `keepSubmitCount`,
`keepFieldsRef` (7.60.0: keeps the registered inputs mounted).

### handleSubmit

Checked on 7.93.0 (source and a test run):

| Case | Result |
| --- | --- |
| validation fails | `onInvalid(errors)` runs; `onValid` does not; focus moves to the first error |
| `onValid` resolves and no error was set | `isSubmitSuccessful` `true` |
| `onValid` calls `setError` (field or `root.*`) before it resolves | `isSubmitSuccessful` `false`: it is `true` only when `errors` is empty at the end |
| `onValid` catches a failure without `setError` | `isSubmitSuccessful` `true` |
| `onValid` throws or rejects | `handleSubmit` rethrows it, `isSubmitSuccessful` `false`, nothing enters `errors` |
| a field registered with `disabled: true` | left out of the submitted values (`undefined`) |
| return value | the promise resolves with what `onValid` returns (7.84.0) |

`isSubmitting` stays `true` only while the promise `onValid` returns is
pending: a request started without `await` ends it at once.

## formState

| Property | Since | Meaning |
| --- | --- | --- |
| `errors` | | stored errors, in the form's shape (`validation.md` § Error shape) |
| `isDirty` / `dirtyFields` | | differs from `defaultValues`: whole form / per field. `File`, class instances and objects with prototype methods are not compared |
| `touchedFields` | | fields the user focused and left |
| `defaultValues` | 7.37.0 | the current defaults, after `reset` |
| `isSubmitted` / `submitCount` | | a submit happened (until `reset`) / how many |
| `isSubmitting` | | `onValid` is pending |
| `isSubmitSuccessful` | | the last submit ended with no thrown error and no error set (table above) |
| `isValid` | | no error right now; `setError` forces `false` until the next validation; not computed while `disabled`; with `mode: "onSubmit"` it can be `false` while `errors` is empty |
| `isValidating` / `validatingFields` | `validatingFields` 7.51.0 | a validation is running / which fields |
| `isLoading` | 7.41.0 | async `defaultValues` pending |
| `disabled` | 7.48.0 | the form-level `disabled` option |
| `isReady` | 7.56.0 | the subscription is set up; a child that writes on mount waits for it (`rules/state-wait-isready.md`) |

`formState` is a Proxy: a property updates only in a component that read it
during render (`rules/core-read-formstate-in-render.md`).
