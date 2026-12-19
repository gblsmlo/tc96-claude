---
id: RHF-VAL-06
title: Put every rule in the schema when a resolver is set; register rules do not run
since: "7.0"
docs:
  - https://react-hook-form.com/docs/useform#resolver
  - https://react-hook-form.com/docs/useform/register
---

# Put every rule in the schema when a resolver is set; register rules do not run

The docs state a resolver cannot be used with the built-in validators. With
`resolver` set, `required`, `min`, `max`, `minLength`, `maxLength`,
`pattern` and `validate` on `register` or `Controller` never run, and
nothing reports it. Run on 7.93.0: a `validate` function on a field of a
resolver form was called zero times. `deps` is the exception: it still makes
the named fields validate again, through the schema.

## Bad

```tsx
const signupSchema = z.object({ email: z.email() });
declare function isEmailFree(email: string): Promise<boolean>;

function SignupForm() {
  const { register } = useForm({ resolver: zodResolver(signupSchema), defaultValues: { email: "" } });
  return <input {...register("email", { validate: async (v) => (await isEmailFree(v)) || "Email in use" })} />;
}
```

## Good

```tsx
declare function isEmailFree(email: string): Promise<boolean>;

const signupSchema = z.object({
  email: z.email().refine(isEmailFree, { error: "Email in use" }),
});

function SignupForm() {
  const { register } = useForm({ resolver: zodResolver(signupSchema), defaultValues: { email: "" } });
  return <input {...register("email")} />;
}
```

## Notes

- An I/O check in the schema runs on every validation of the field; whether
  to keep it there or check on submit: `val-async-field-check.md`.
- `zodResolver` parses async by default, so the async refine works; with
  `{ mode: "sync" }` it rejects (`../validation.md § zodResolver`).
- Without a resolver, `register` rules are the layer, and `validate` gets the
  form values as its second argument (7.42.0).
