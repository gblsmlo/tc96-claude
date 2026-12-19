---
id: RHF-ARRAY-03
aliases: [RHF-CTRL-06]
title: Never combine shouldUnregister true with useFieldArray
since: "7.0"
docs:
  - https://react-hook-form.com/docs/usefieldarray
---

# Never combine shouldUnregister true with useFieldArray

The docs state `shouldUnregister: true` is not supported with field arrays:
the hook relies on rows mounting and unmounting to manage its state, so rows
added after mount lose their values on re-render. This holds for the
`useForm` option, the hook's prop, and the option on a field inside a row
(`RHF-CTRL-06`).

## Bad

```tsx
type Team = { members: { email: string }[] };

function TeamForm() {
  const { control, register } = useForm<Team>({ shouldUnregister: true, defaultValues: { members: [{ email: "" }] } });
  const { fields } = useFieldArray({ control, name: "members" });
  return fields.map((f, i) => <input key={f.id} {...register(`members.${i}.email`)} />);
}
```

## Good

```tsx
type Team = { members: { email: string }[] };

function TeamForm() {
  const { control, register } = useForm<Team>({ defaultValues: { members: [{ email: "" }] } });
  const { fields } = useFieldArray({ control, name: "members" });
  return fields.map((f, i) => <input key={f.id} {...register(`members.${i}.email`)} />);
}
```

## Notes

- Drop a hidden field elsewhere in the form with `unregister`
  (`state-unregister-hidden-field.md`).
