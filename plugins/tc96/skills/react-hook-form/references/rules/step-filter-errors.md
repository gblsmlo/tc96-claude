---
id: RHF-STEP-05
title: In a single-form wizard, show and gate only the current step's fields
since: "7.0"
docs:
  - https://react-hook-form.com/docs/useform/trigger
  - https://react-hook-form.com/docs/useform/formstate
---

# In a single-form wizard, show and gate only the current step's fields

When one form spans the steps (the exception in `step-form-per-step.md`),
`isValid` belongs to the whole form, and a resolver validation can fill
`errors` for fields on later steps. Gate "Next" with
`await trigger(stepFields)` and render only the errors of the step's fields.

## Bad

```tsx
type Signup = { email: string; password: string; plan: string };

function AccountStep({ onNext }: { onNext: () => void }) {
  const { register, formState: { isValid, errors } } = useFormContext<Signup>();
  return (
    <>
      <input {...register("email")} />
      <input type="password" {...register("password")} />
      {Object.values(errors).map((e) => <p key={e?.message} role="alert">{e?.message}</p>)}
      <button type="button" disabled={!isValid} onClick={onNext}>Next</button>
    </>
  );
}
```

## Good

```tsx
type Signup = { email: string; password: string; plan: string };
const accountFields = ["email", "password"] as const;

function AccountStep({ onNext }: { onNext: () => void }) {
  const { register, trigger, control } = useFormContext<Signup>();
  const { errors } = useFormState({ control, name: [...accountFields] });
  return (
    <>
      <input {...register("email")} />
      <input type="password" {...register("password")} />
      {accountFields.map((f) => errors[f] && <p key={f} role="alert">{errors[f]?.message}</p>)}
      <button type="button" onClick={async () => { if (await trigger([...accountFields])) onNext(); }}>Next</button>
    </>
  );
}
```

## Notes

- `trigger` with an array re-renders the whole form state; once per step
  change it is fine (`val-trigger-scope.md`).
