---
id: RHF-CTX-02
title: Put the method you use in an effect's dependencies, not the whole form object
since: "7.0"
docs:
  - https://react-hook-form.com/docs/useform
  - https://react-hook-form.com/docs/useformcontext
---

# Put the method you use in an effect's dependencies, not the whole form object

The object returned by `useForm` or `useFormContext` is not a stable value to
depend on: the docs warn against listing it whole. The methods (`reset`,
`setValue`, `trigger`, `subscribe`) are stable. Depending on the object
re-runs the effect when unrelated state changes, and an effect that writes to
the form from there loops.

## Bad

```tsx
type Profile = { name: string };
declare const loadedProfile: Profile | undefined;

function ProfileEditor() {
  const methods = useForm<Profile>({ defaultValues: { name: "" } });
  useEffect(() => {
    if (loadedProfile) methods.reset(loadedProfile);
  }, [methods]);
  return <input {...methods.register("name")} />;
}
```

## Good

```tsx
type Profile = { name: string };
declare const loadedProfile: Profile | undefined;

function ProfileEditor() {
  const { register, reset } = useForm<Profile>({ defaultValues: { name: "" } });
  useEffect(() => {
    if (loadedProfile) reset(loadedProfile);
  }, [reset]);
  return <input {...register("name")} />;
}
```

## Notes

- Data that arrives after mount fills the form through the `values` option,
  with no effect at all (`remote-values-option.md`).
