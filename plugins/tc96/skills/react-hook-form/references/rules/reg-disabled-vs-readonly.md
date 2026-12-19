---
id: RHF-REG-05
title: Use disabled only to drop a field from the submit; readOnly to show it
since: "7.13"
docs:
  - https://react-hook-form.com/docs/useform/register
  - https://react-hook-form.com/docs/useform/handlesubmit
---

# Use disabled only to drop a field from the submit; readOnly to show it

`register(name, { disabled: true })` makes the field's value `undefined`:
it leaves the submitted values, built-in rules skip it, and a resolver
receives `undefined` for it. That matches native HTML, and it is the
opposite of "show it, do not let the user edit it".

## Bad

```tsx
function AccountForm({ accountId }: { accountId: string }) {
  const { register, handleSubmit } = useForm({ defaultValues: { accountId, nickname: "" } });
  return (
    <form onSubmit={handleSubmit((data) => console.log(data.accountId))}>
      <input {...register("accountId", { disabled: true })} />
      <input {...register("nickname")} />
    </form>
  );
}
```

Run on 7.93.0: `data.accountId` is `undefined`.

## Good

```tsx
function AccountForm({ accountId }: { accountId: string }) {
  const { register, handleSubmit } = useForm({ defaultValues: { accountId, nickname: "" } });
  return (
    <form onSubmit={handleSubmit((data) => console.log(data.accountId))}>
      <input {...register("accountId")} readOnly />
      <input {...register("nickname")} />
    </form>
  );
}
```

## Notes

- To freeze a block of fields and keep their values, `readOnly` on each, or
  `<fieldset disabled>` for the look; the form-level `disabled` option is for
  locking the whole form during async work.
- `Controller` and `useController` take `disabled` too (7.46.0), with the same
  effect on the submit.
