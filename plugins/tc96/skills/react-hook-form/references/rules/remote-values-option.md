---
id: RHF-BRIDGE-03
title: Fill a form from remote data with the values option, not with static defaultValues
since: "7.41"
docs:
  - https://react-hook-form.com/docs/useform#values
  - https://react-hook-form.com/docs/useform#resetOptions
---

# Fill a form from remote data with the values option, not with static defaultValues

`defaultValues` is read once and cached. Data that arrives after the first
render (a query that resolves, a refetch) never reaches a form that got it
as `defaultValues`, and the form shows the empty shape or a stale copy.
`values` (7.41.0) is reactive: when the object changes (deep compare), the
form resets to it per `resetOptions`. Keep `defaultValues` for the shape and
pass the remote data as `values`, with `keepDirtyValues` so a refetch does
not overwrite what the user is editing.

## Bad

```tsx
type Profile = { name: string; email: string };
declare function useProfileQuery(): { data: Profile | undefined };

function ProfileForm() {
  const { data } = useProfileQuery();
  const { register } = useForm<Profile>({ defaultValues: data ?? { name: "", email: "" } });
  return <input {...register("name")} />;
}
```

`data` is `undefined` on the first render; the form keeps the empty values.

## Good

```tsx
type Profile = { name: string; email: string };
declare function useProfileQuery(): { data: Profile | undefined };

function ProfileForm() {
  const { data } = useProfileQuery();
  const { register } = useForm<Profile>({
    defaultValues: { name: "", email: "" },
    values: data,
    resetOptions: { keepDirtyValues: true },
  });
  return <input {...register("name")} />;
}
```

## Notes

- Run on 7.93.0: the user's typed `name` survived the data arriving, and the
  untouched `email` took the server value. The `reset` docs ask for
  `dirtyFields` to be subscribed for `keepDirtyValues`; the run kept the
  value without it, so subscribing is a safeguard, not a requirement seen.
- `values` replaces the `defaultValues` baseline unless
  `keepDefaultValues: true`, so after the data lands, `isDirty` compares
  against the server copy.
- A form that must not move while the user edits can mount only after the
  data arrived, with `defaultValues: data`, or move the baseline with
  `resetDefaultValues` (7.77.0).
- Alias of the React rule that remote data never becomes a local snapshot
  (`REACT-PAT-03`). The query and its cache are the data layer's (the
  `tanstack-query` skill); who owns the submit is the `react-form` skill's.
