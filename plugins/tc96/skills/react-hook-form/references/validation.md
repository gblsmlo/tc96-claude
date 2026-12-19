---
description: The three validation layers, zodResolver options and error mapping, error shape and lifetimes, native validation.
docs:
  - https://react-hook-form.com/docs/useform
  - https://react-hook-form.com/docs/useform/seterror
  - https://react-hook-form.com/docs/useform/trigger
  - https://react-hook-form.com/docs/useform/handlesubmit
  - https://github.com/react-hook-form/resolvers
---

# Validation, resolvers and errors

Scope: when react-hook-form 7.x validates, how `zodResolver` of
`@hookform/resolvers` turns a Zod schema into form errors, the error shape
and how long each error lives. Checked on react-hook-form 7.93.0,
@hookform/resolvers 7.0.22 and zod 4.6.7, by reading the source and running
the cases marked "run". How to write the schema is the zod skill's: this file
points there and never restates a Zod rule.

## Three layers, one at a time

| Layer | Where | Runs with a resolver? |
| --- | --- | --- |
| field rules | `register(name, { required, min, validate, ... })`, `Controller rules` | no (`rules/val-no-rules-with-resolver.md`) |
| schema | `useForm({ resolver: zodResolver(schema) })` | it is the resolver |
| form-level | `useForm({ validate })` (7.72.0) | no (`rules/val-resolver-or-validate.md`) |

The server validates again whatever the form does (`rules/core-server-revalidates.md`).

## When it runs

`mode` decides validation before the first submit, `reValidateMode` after it
(defaults and options: `api-useform.md` § Options; choice:
`rules/val-mode.md`). With a resolver, a change or blur runs the whole schema
and keeps only the issues of the changed field, so the cost of a field check
is the cost of the whole schema. `trigger(name)` validates on demand
(`rules/val-trigger-scope.md`); `deps` re-validates named neighbours
(`api-fields.md` § register).

## zodResolver

```ts
import { zodResolver } from "@hookform/resolvers/zod";

const signupSchema = z.object({ email: z.email(), age: z.number().int().min(18) });

const resolver = zodResolver(signupSchema);
const syncResolver = zodResolver(signupSchema, { reportInput: false }, { mode: "sync" });
const rawResolver = zodResolver(signupSchema, undefined, { raw: true });
```

| Argument | Holds |
| --- | --- |
| `schema` | a Zod 4 schema (needs resolvers 5.1.0 or later) or a Zod 3 schema; anything else throws "Invalid input: not a Zod schema" |
| `schemaOptions` | the parse params of Zod (`error`, `reportInput`, `jitless`): `../../zod/references/rules/error-custom-messages.md` for `error` |
| `resolverOptions.mode` | `"async"` (default, `parseAsync`) or `"sync"` (`parse`). Run: with `"sync"` a schema with an async refine rejects; with the default it validates. Async schema rules: `../../zod/references/rules/parse-async-schemas.md`. |
| `resolverOptions.raw` | `true`: `handleSubmit` receives the raw input instead of the parsed output, and the resolver's output type is `z.input`. Run. |

Run: `handleSubmit` receives the schema's output, transforms and defaults
applied (`{ age: "42" }` through `z.string().transform(Number)` arrives as
`{ age: 42 }`). The types follow: `typing.md`.

How issues become `errors`, run on the versions above:

| Zod issue | Form error |
| --- | --- |
| `path: ["items", 1, "qty"]` | `errors.items[1].qty`, `{ type: issue.code, message: issue.message }`; `errors.items[0]` is `undefined` |
| two issues on one path | the first one only; with `criteriaMode: "all"` every message also goes to `errors.<path>.types`, keyed by code (`{ too_small, invalid_format }`) |
| `path: []` (an object-level refine without `path`) | `errors[""]`, which no field shows: set the path (`rules/val-cross-field-refine.md`) |
| `invalid_union` | the issues of the union option with the fewest issues |
| a thrown error that is not a `ZodError` | rethrown: `handleSubmit` rejects |

The issue shape and codes are `../../zod/references/errors.md § Issue shape`;
the messages are set in the schema (`../../zod/references/rules/error-custom-messages.md`).
A resolver written by hand returns `{ values, errors }` with errors nested in
the form's shape; flat keys (`"items.1.qty"`) are not read. The resolver is
cached; `context` reaches it as the second argument.

## Error shape

```ts
type Invoice = { email: string; items: { qty: number }[] };
declare const errors: FieldErrors<Invoice>;

errors.email?.message;             // FieldError: { type, message?, types?, ref? }
errors.items?.[1]?.qty?.message;   // nested and array errors follow the values' shape
errors.items?.root?.message;       // useFieldArray rules (7.34.0)
errors.root?.serverError?.message; // set by setError("root.serverError", ...); belongs to no field
```

`errors.<field>.types` is filled only with `criteriaMode: "all"`. The
form-level `validate` option writes a string result to `errors.form`.

## Error lifetimes

Run with a resolver, `mode: "onChange"`:

| Error | Set by | Cleared when |
| --- | --- | --- |
| a field error from validation | the resolver or field rules | that field validates clean |
| `setError("email", ...)` | your code | `email` validates again (a change, a blur per mode, `trigger("email")`) or the next submit, since the submit replaces `errors` with the schema's result |
| `setError("root.<key>", ...)` | your code | the next submit |
| the `errors` option | outside state | when that object changes |

`setError` forces `isValid` to `false` until the next validation, and does
not block a submit on its own. `shouldFocus` needs a ref on a field that is
not disabled. Where a server error goes: `rules/err-server-error-setError.md`,
`rules/err-root-survives.md`.

## Async checks

`isValidating` and `validatingFields` (7.51.0) are `true` while an async
rule or an async schema runs. With `reValidateMode: "onChange"` an async
check runs on every keystroke after the first error; the library neither
debounces nor cancels it (`rules/val-async-field-check.md`).

## Native browser validation

| Option | Does |
| --- | --- |
| `shouldUseNativeValidation` (7.9.0) | reports errors through `setCustomValidity`, so `:invalid` CSS and the browser bubble work; `mode` `onSubmit` or `onChange` only; messages must be strings; needs `register` or a `Controller` whose `ref` is a DOM element |
| `progressive` (7.44.0) | only adds `required`, `min`, `max`, `minLength`, `maxLength`, `pattern` to the inputs, so the browser checks them before hydration |

They are independent (`rules/val-native-validation.md`,
`rules/val-progressive-not-native.md`).
