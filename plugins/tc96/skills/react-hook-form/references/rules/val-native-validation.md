---
id: RHF-VAL-08
title: Pair shouldUseNativeValidation with onSubmit or onChange and string messages
since: "7.9"
docs:
  - https://react-hook-form.com/docs/useform#shouldUseNativeValidation
---

# Pair shouldUseNativeValidation with onSubmit or onChange and string messages

`shouldUseNativeValidation` reports errors through the browser's
`setCustomValidity`. The docs limit it to `mode` `"onSubmit"` or
`"onChange"`, messages that are strings, and fields whose `ref` reaches a DOM
input. Outside those, errors do not reach the browser.

## Bad

```tsx
function NewsletterForm() {
  const { register } = useForm({ shouldUseNativeValidation: true, mode: "onBlur", defaultValues: { email: "" } });
  return <input {...register("email", { required: true })} />;
}
```

`mode: "onBlur"` is outside the supported modes, and `required: true` gives
no message.

## Good

```tsx
function NewsletterForm() {
  const { register } = useForm({ shouldUseNativeValidation: true, mode: "onSubmit", defaultValues: { email: "" } });
  return <input {...register("email", { required: "Enter your email" })} />;
}
```

## Notes

- With a resolver, the messages come from the schema's issues and are
  strings already.
