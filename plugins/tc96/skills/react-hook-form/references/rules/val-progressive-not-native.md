---
id: RHF-VAL-09
title: Do not treat progressive as native validation; they are independent options
since: "7.44"
docs:
  - https://react-hook-form.com/docs/useform#progressive
  - https://react-hook-form.com/docs/useform#shouldUseNativeValidation
---

# Do not treat progressive as native validation; they are independent options

`progressive: true` only makes `register` return `required`, `min`, `max`,
`minLength`, `maxLength` and `pattern` as HTML attributes, so the browser
checks them before the JavaScript loads. It does not route the library's
errors to the browser; that is `shouldUseNativeValidation`. Turning one on
does not turn on the other.

## Bad

```tsx
function JoinForm() {
  // expects browser bubbles for resolver errors; progressive does not do that
  const { register } = useForm({ progressive: true, defaultValues: { name: "" } });
  return <input {...register("name", { minLength: { value: 2, message: "Too short" } })} />;
}
```

## Good

```tsx
function JoinForm() {
  const { register } = useForm({ progressive: true, shouldUseNativeValidation: true, defaultValues: { name: "" } });
  return <input {...register("name", { required: "Enter your name", minLength: { value: 2, message: "Too short" } })} />;
}
```

## Notes

- `progressive` emits attributes from `register` rules only; a resolver's
  schema adds none.
