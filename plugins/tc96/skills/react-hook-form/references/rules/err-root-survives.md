---
id: RHF-ERR-04
title: Put a server error that must outlive the field's next validation under root
since: "7.0"
docs:
  - https://react-hook-form.com/docs/useform/seterror
---

# Put a server error that must outlive the field's next validation under root

An error set on a field is replaced the next time that field validates: a
keystroke under `reValidateMode: "onChange"`, a blur, a `trigger`, and with
a resolver also the next submit, which replaces all errors with the
schema's result (run on 7.93.0). That suits "this email is taken". A message
about the request as a whole ("service unavailable") set on a field vanishes
on the first keystroke; under `root.<key>` it stays until the next submit.

## Bad

```tsx
function PaymentForm({ charge }: { charge: (card: string) => Promise<Response> }) {
  const { register, handleSubmit, setError, formState: { errors } } = useForm({ defaultValues: { card: "" } });
  const onValid = handleSubmit(async ({ card }) => {
    const response = await charge(card);
    if (response.status === 503) setError("card", { type: "503", message: "Payments are down, try later" });
  });
  return <form onSubmit={onValid}><input {...register("card")} />{errors.card?.message}</form>;
}
```

## Good

```tsx
function PaymentForm({ charge }: { charge: (card: string) => Promise<Response> }) {
  const { register, handleSubmit, setError, formState: { errors } } = useForm({ defaultValues: { card: "" } });
  const onValid = handleSubmit(async ({ card }) => {
    const response = await charge(card);
    if (response.status === 503) setError("root.unavailable", { type: "503", message: "Payments are down, try later" });
  });
  return (
    <form onSubmit={onValid}>
      <input {...register("card")} />
      {errors.root?.unavailable && <p role="alert">{errors.root.unavailable.message}</p>}
    </form>
  );
}
```

## Notes

- A message that must survive the next submit too is application state, not
  a form error.
