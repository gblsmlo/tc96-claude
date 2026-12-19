---
id: RHF-CORE-02
title: Read every formState property you render unconditionally, during render
since: "7.0"
docs:
  - https://react-hook-form.com/docs/useform/formstate
---

# Read every formState property you render unconditionally, during render

`formState` is a Proxy that subscribes a component only to the properties
that component read during its render. A property read behind `&&`, `||`, a
ternary or an `if` is not read on renders where the condition short-circuits,
so it is not subscribed and stops updating. A property read only in a
handler or an effect is never subscribed.

## Bad

```tsx
function SaveBar() {
  const { formState } = useForm({ defaultValues: { title: "" } });
  // while isDirty is false, `||` short-circuits and isValid is never read
  return <button disabled={!formState.isDirty || !formState.isValid}>Save</button>;
}
```

The button can stay disabled after the form becomes valid.

## Good

```tsx
function SaveBar() {
  const { formState: { isDirty, isValid } } = useForm({ defaultValues: { title: "" } });
  return <button disabled={!isDirty || !isValid}>Save</button>;
}
```

Destructuring at the top reads both properties on every render.

## Notes

- The defect is the conditional access, not keeping the object:
  `const { formState } = useForm(); <p>{formState.errors.title?.message}</p>`
  reads `errors` on every render and works.
- `useFormState` has the same Proxy (`state-useformstate-nested.md`).
- In a test with `renderHook`, read the properties inside the callback, or
  they never update (`../testing-forms.md § Testing a hook-level fact`).
