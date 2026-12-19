---
id: RHF-VAL-05
title: Check fields against each other in the schema, with the issue path on the field to fix
since: "7.0"
docs:
  - https://react-hook-form.com/docs/useform#resolver
---

# Check fields against each other in the schema, with the issue path on the field to fix

A rule that compares two fields belongs on the object that holds both, as
`../../../zod/references/rules/refine-cross-field.md` (`ZOD-REFINE-03`)
writes it. On the form side, the issue's `path` decides where the message
shows: `zodResolver` puts a path-less issue under `errors[""]`, which no
field renders (run on 7.93.0). Two `validate` functions, one per field,
duplicate the rule and do not run at all under a resolver.

## Bad

```tsx
const passwordSchema = z
  .object({ password: z.string().min(8), confirm: z.string() })
  .refine((v) => v.password === v.confirm, "Passwords do not match");

function PasswordForm() {
  const { register, formState: { errors } } = useForm({
    resolver: zodResolver(passwordSchema),
    defaultValues: { password: "", confirm: "" },
  });
  return (
    <>
      <input type="password" {...register("password")} />
      <input type="password" {...register("confirm")} />
      {errors.confirm && <p role="alert">{errors.confirm.message}</p>}
    </>
  );
}
```

The message never shows.

## Good

```tsx
const passwordSchema = z
  .object({ password: z.string().min(8), confirm: z.string() })
  .refine((v) => v.password === v.confirm, { error: "Passwords do not match", path: ["confirm"] });

function PasswordForm() {
  const { register, formState: { errors } } = useForm({
    resolver: zodResolver(passwordSchema),
    mode: "onTouched",
    defaultValues: { password: "", confirm: "" },
  });
  return (
    <>
      <input type="password" {...register("password", { deps: ["confirm"] })} />
      <input type="password" {...register("confirm")} />
      {errors.confirm && <p role="alert">{errors.confirm.message}</p>}
    </>
  );
}
```

`deps` re-validates `confirm` when `password` changes after the first
validation, so the message clears or appears without touching `confirm`
(run on 7.93.0, with the resolver).

## Notes

- Zod skips an object refine while a field has a type error; the `when`
  option in ZOD-REFINE-03 runs it anyway.
