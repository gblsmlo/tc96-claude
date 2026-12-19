---
id: TSF-CORE-03
title: Create the form once the record it edits has loaded
since: "1.0"
docs:
  - https://tanstack.com/form/latest/docs/framework/react/guides/async-initial-values
  - https://tanstack.com/form/latest/docs/framework/react/reference/functions/useForm
---

# Create the form once the record it edits has loaded

An edit form that renders its inputs before the record arrives starts from empty defaults. When
the user types into one field first, the form is touched, and the record that arrives later is
ignored for every field, not only the one typed into: saving then sends blanks over the stored
values. Render the inputs only when the record is there, in a component that receives it as a
prop, keyed by the record's id so another record starts a new form.

## Bad

```tsx
type ProfileDraft = { displayName: string; bio: string };

declare function useProfile(id: string): { data: ProfileDraft | undefined };

function EditProfile({ id }: { id: string }) {
  const { data } = useProfile(id);
  const form = useForm({
    defaultValues: { displayName: data?.displayName ?? "", bio: data?.bio ?? "" },
    onSubmit: async ({ value }) => console.log(value),
  });
  return (
    <form.Field name="displayName">
      {(field) => <input value={field.state.value} onChange={(e) => field.handleChange(e.target.value)} />}
    </form.Field>
  );
}
```

Run on 1.33.6: typing `typed` into `displayName` before the data loads leaves the values at
`{ displayName: "typed", bio: "" }` after `{ displayName: "Ana", bio: "Hi" }` arrives.

## Good

```tsx
type ProfileDraft = { displayName: string; bio: string };

declare function useProfile(id: string): { data: ProfileDraft | undefined };

function EditProfile({ id }: { id: string }) {
  const { data } = useProfile(id);
  if (!data) return <p>Loading…</p>;
  return <ProfileForm key={id} profile={data} />;
}

function ProfileForm({ profile }: { profile: ProfileDraft }) {
  const form = useForm({
    defaultValues: profile,
    onSubmit: async ({ value }) => console.log(value),
  });
  return (
    <form.Field name="displayName">
      {(field) => <input value={field.state.value} onChange={(e) => field.handleChange(e.target.value)} />}
    </form.Field>
  );
}
```

The form exists only with the record in hand; a different `id` remounts it with fresh defaults.

## Notes

- Seen on 1.33.6: while no field is touched, a re-render with new `defaultValues` replaces the
  values (a background refetch overwrites the form); once any field is touched, new
  `defaultValues` are ignored. The Good form makes both cases moot.
- After a save, making the saved record the new baseline is `form.reset(saved)`
  (`submit-reset.md`).
- How the record is fetched, cached and kept fresh is `tanstack-query`'s; this rule only says
  when the form is created.
