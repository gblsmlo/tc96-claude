---
id: RHF-STATE-04
title: List the whole formState in an effect that reads it through the object
since: "7.0"
docs:
  - https://react-hook-form.com/docs/useform/formstate
---

# List the whole formState in an effect that reads it through the object

`formState` updates are batched, and the docs say an effect that subscribes
through it lists the whole `formState` object. `[formState.errors]` does not
fire on the updates you expect. A property already destructured in the
component body is a plain value and is listed by itself.

## Bad

```tsx
declare function focusSummary(): void;

function CheckoutForm() {
  const { register, formState } = useForm({ defaultValues: { card: "" } });
  useEffect(() => {
    if (formState.errors.card) focusSummary();
  }, [formState.errors]);
  return <input {...register("card", { required: true })} />;
}
```

## Good

```tsx
declare function focusSummary(): void;

function CheckoutForm() {
  const { register, formState } = useForm({ defaultValues: { card: "" } });
  useEffect(() => {
    if (formState.errors.card) focusSummary();
  }, [formState]);
  return <input {...register("card", { required: true })} />;
}
```

## Notes

- Destructured form, also right: `const { isSubmitSuccessful } = formState`
  then `[isSubmitSuccessful]` (`state-reset-after-submit.md`).
- An effect to react to a failed submit is often `handleSubmit`'s invalid
  callback instead (`err-invalid-callback-telemetry.md`).
