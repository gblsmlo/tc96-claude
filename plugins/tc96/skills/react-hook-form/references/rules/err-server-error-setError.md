---
id: RHF-ERR-02
title: Bring server errors into the form with setError, on the field or under root
since: "7.0"
docs:
  - https://react-hook-form.com/docs/useform/seterror
---

# Bring server errors into the form with setError, on the field or under root

The form already knows how to show an error next to a field, tie it for
screen readers and focus it. A server rejection shown in a toast or an
`alert` skips all of that and leaves the field looking valid. Map each field
error onto its path with `setError`; put an error that belongs to no field
under `root.<key>`.

## Bad

```tsx
type Signup = { email: string; password: string };
declare function createAccount(data: Signup): Promise<{ ok: true } | { ok: false; fieldErrors: Partial<Record<keyof Signup, string>> }>;
declare function toast(message: string): void;

function SignupForm() {
  const { register, handleSubmit } = useForm<Signup>({ defaultValues: { email: "", password: "" } });
  const onValid = handleSubmit(async (data) => {
    const result = await createAccount(data);
    if (!result.ok) toast(Object.values(result.fieldErrors).join(", "));
  });
  return <form onSubmit={onValid}><input {...register("email")} /></form>;
}
```

## Good

```tsx
type Signup = { email: string; password: string };
declare function createAccount(data: Signup): Promise<{ ok: true } | { ok: false; fieldErrors: Partial<Record<keyof Signup, string>> }>;

function SignupForm() {
  const { register, handleSubmit, setError, formState: { errors } } = useForm<Signup>({
    defaultValues: { email: "", password: "" },
  });
  const onValid = handleSubmit(async (data) => {
    const result = await createAccount(data);
    if (result.ok) return;
    const entries = Object.entries(result.fieldErrors) as [keyof Signup, string][];
    if (entries.length === 0) {
      setError("root.serverError", { type: "server", message: "Could not create the account" });
      return;
    }
    entries.forEach(([field, message], i) => setError(field, { type: "server", message }, { shouldFocus: i === 0 }));
  });
  return (
    <form onSubmit={onValid}>
      <input {...register("email")} />
      {errors.email && <p role="alert">{errors.email.message}</p>}
      {errors.root?.serverError && <p role="alert">{errors.root.serverError.message}</p>}
    </form>
  );
}
```

## Notes

- How long each kind of error stays: `../validation.md § Error lifetimes`;
  when it must outlive the field's next validation: `err-root-survives.md`.
- A server body built from Zod issues maps by path
  (`../../../zod/references/errors.md § Mapping to form fields`).
- Run on 7.93.0: `setError` inside `onValid` makes that submit's
  `isSubmitSuccessful` `false` (`state-reset-after-submit.md`).
- Which component owns the submit and its pending state is the `react-form`
  skill's decision.
