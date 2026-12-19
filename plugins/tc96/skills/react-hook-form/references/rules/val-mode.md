---
id: RHF-VAL-03
title: Choose mode on purpose; onChange needs a written reason
since: "7.0"
docs:
  - https://react-hook-form.com/docs/useform#mode
---

# Choose mode on purpose; onChange needs a written reason

`mode` decides when the first errors appear. `"onChange"` validates on every
keystroke before the user finished typing: "invalid email" shows on the
first character, and with a resolver each keystroke runs the whole schema.
The docs warn about its performance cost.

## Bad

```tsx
const signupSchema = z.object({ email: z.email({ error: "Enter a valid email" }) });

function SignupForm() {
  const { register } = useForm({ resolver: zodResolver(signupSchema), mode: "onChange", defaultValues: { email: "" } });
  return <input {...register("email")} />;
}
```

## Good

```tsx
const signupSchema = z.object({ email: z.email({ error: "Enter a valid email" }) });

function SignupForm() {
  const { register } = useForm({ resolver: zodResolver(signupSchema), mode: "onTouched", defaultValues: { email: "" } });
  return <input {...register("email")} />;
}
```

## Notes

| `mode` | First validation | Use |
| --- | --- | --- |
| `onSubmit` (default) | on submit | most forms |
| `onTouched` | first blur, then every change | errors as soon as the user leaves a field |
| `onBlur` | each blur | long forms |
| `onChange` | each change | a live checklist (password rules), with a comment saying so |
| `all` | blur and change | rarely |

- `reValidateMode` (default `onChange`) applies after the first submit.
- Both are reactive since 7.56.0.
