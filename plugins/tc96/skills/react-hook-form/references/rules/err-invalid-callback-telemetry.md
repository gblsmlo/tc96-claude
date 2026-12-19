---
id: RHF-ERR-07
title: Log validation failures in handleSubmit's invalid callback, not in an effect on errors
since: "7.0"
docs:
  - https://react-hook-form.com/docs/useform/handlesubmit
---

# Log validation failures in handleSubmit's invalid callback, not in an effect on errors

`handleSubmit(onValid, onInvalid)` calls `onInvalid(errors)` once per
submit that fails validation. An effect watching `errors` fires on every
change of the error object, including each keystroke that fixes or breaks a
field, and depends on the batching rules of `formState`.

## Bad

```tsx
declare function track(event: string, data: object): void;

function ApplyForm() {
  const { register, formState } = useForm({ defaultValues: { name: "" } });
  useEffect(() => {
    if (Object.keys(formState.errors).length) track("form_invalid", { fields: Object.keys(formState.errors) });
  }, [formState]);
  return <input {...register("name", { required: true })} />;
}
```

## Good

```tsx
declare function track(event: string, data: object): void;

function ApplyForm({ apply }: { apply: (data: { name: string }) => Promise<void> }) {
  const { register, handleSubmit } = useForm({ defaultValues: { name: "" } });
  const onSubmit = handleSubmit(apply, (errors) => track("form_invalid", { fields: Object.keys(errors) }));
  return <form onSubmit={onSubmit}><input {...register("name", { required: true })} /></form>;
}
```

## Notes

- Never send the field values with the event; field names and error types
  are enough (`../../../zod/references/rules/error-no-raw-input.md`).
