---
id: RHF-ERR-06
title: Pass the errors option a stable object, never an inline literal
since: "7.49"
docs:
  - https://react-hook-form.com/docs/useform#errors
---

# Pass the errors option a stable object, never an inline literal

`useForm({ errors })` (7.49.0) syncs errors from outside, such as a server
function's result. The form re-applies them when the object changes; the
docs say to keep its reference stable to avoid infinite re-renders. A literal
built in the render is a new object every time.

## Bad

```tsx
type Result = { fieldErrors?: { email?: string } } | null;

function InviteForm({ result }: { result: Result }) {
  const { register } = useForm({
    defaultValues: { email: "" },
    errors: result?.fieldErrors?.email ? { email: { type: "server", message: result.fieldErrors.email } } : undefined,
  });
  return <input {...register("email")} />;
}
```

## Good

```tsx
type Result = { fieldErrors?: { email?: string } } | null;

function InviteForm({ result }: { result: Result }) {
  const emailError = result?.fieldErrors?.email;
  const errors = useMemo(
    () => (emailError ? { email: { type: "server", message: emailError } } : undefined),
    [emailError],
  );
  const { register } = useForm({ defaultValues: { email: "" }, errors });
  return <input {...register("email")} />;
}
```

## Notes

- `setError` inside `onValid` needs no stable object and is the simpler
  path when the result is known there (`err-server-error-setError.md`).
