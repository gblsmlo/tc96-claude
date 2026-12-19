---
description: "createFormHook, pre-bound components, withForm, withFieldGroup and the context fallback."
docs:
  - https://tanstack.com/form/latest/docs/framework/react/guides/form-composition
  - https://tanstack.com/form/latest/docs/framework/react/reference/functions/createFormHook
  - https://tanstack.com/form/latest/docs/framework/react/reference/functions/createFormHookContexts
  - https://tanstack.com/form/latest/docs/framework/react/guides/form-groups
---

# Composition

Scope: the APIs of `@tanstack/react-form` 1.33.6 that share field UI and split a form across
components. Which to reach for:

| The code needs | API | Rule |
| --- | --- | --- |
| the same field markup in many forms | `createFormHook` with `fieldComponents` | `rules/comp-form-hook.md` |
| a submit button or other form-wide piece in many forms | `formComponents`, rendered in `form.AppForm` | `rules/comp-form-hook.md` |
| one big form split into section components | `withForm` | `rules/comp-split-with-form.md` |
| the same group of fields in different forms | `withFieldGroup` | § withFieldGroup |
| a step of a wizard validated and submitted on its own | `form.FormGroup` | `api-form.md § Components and hooks of the form` |
| the form below a component that cannot take props | `useTypedAppFormContext` | § Context fallback |

## createFormHook

One module per app creates the contexts, another the hook:

```tsx
export const { fieldContext, formContext, useFieldContext, useFormContext } = createFormHookContexts();

export const { useAppForm, withForm, withFieldGroup, useTypedAppFormContext } = createFormHook({
  fieldContext,
  formContext,
  fieldComponents: {},
  formComponents: {},
});
```

`useAppForm` takes every `useForm` option and returns the form with `AppField` and `AppForm`
added. `extendForm({ fieldComponents, formComponents })` on the object `createFormHook` returned
adds components for one team; a name that already exists is a type error. The docs advise at most
3 to 5 chained extensions, for TypeScript performance.

## Pre-bound field components

A field component calls `useFieldContext<TValue>()` from the same contexts module and is rendered
through `form.AppField name=… children={(field) => <field.TextField … />}`. It reads meta with
`useSelector(field.store, (state) => state.meta.errors)`: it is outside the `form.Field` render
function, which is what keeps `field.state` current. The context holds the field instance, not
its state, so providing it does not re-render consumers. A form component calls
`useFormContext()` and is rendered inside `form.AppForm`.

Components can be `lazy(() => import(…))` in `fieldComponents`, with a `Suspense` boundary above
the form, so a form loads only the components it renders.

## withForm

`withForm({ ...formOptions, props, render })` returns a component taking `form` and the `props`;
the `defaultValues` there only type the `form` prop. `render` is a named `function` (an arrow
trips ESLint's hooks rule). Rule: `rules/comp-split-with-form.md`.

## withFieldGroup

`withFieldGroup({ defaultValues, props, render })` (1.15) builds a group of fields usable in any
form whose values contain that shape. `render` receives `group` instead of `form`, with
`group.AppField`, `group.Field`, `group.Subscribe`, `group.AppForm`, `group.getFieldValue` and
`group.store`. Mount it with `fields`:

| `fields` | Where the group's values live |
| --- | --- |
| `"account"` or `` `accounts[${i}]` `` | under that path |
| `{ password: "password", confirm_password: "confirm_password" }` | at the mapped keys (objects only, not top-level arrays or records) |
| `createFieldMap(defaultValues)` | at the same keys at the top level |

`withFieldGroup` takes no validators and the host form may have any, so the group's error types
are `unknown`; render them through the project's error formatter (`rules/field-error-display.md`). `onSubmitMeta` on the
group restricts it to forms with that meta. Cross-field checks inside a group use
`group.getFieldValue`, with `onChangeListenTo` on the dependent field (1.20).

## Context fallback

`useTypedAppFormContext({ ...formOptions })` (1.28) reads the form from the nearest `form.AppForm`
when it cannot be passed as a prop (a router `<Outlet />`). It trusts the options it is given: a
mismatch with the real form is not a type error and fails at runtime. Use it only where `withForm`
cannot reach.
