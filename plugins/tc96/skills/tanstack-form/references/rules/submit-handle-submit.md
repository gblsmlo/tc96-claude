---
id: TSF-SUBMIT-01
title: Submit through form.handleSubmit and await the save inside onSubmit
since: "1.0"
docs:
  - https://tanstack.com/form/latest/docs/framework/react/guides/submission-handling
  - https://tanstack.com/form/latest/docs/reference/classes/FormApi
---

# Submit through form.handleSubmit and await the save inside onSubmit

`form.handleSubmit()` runs every validator, marks every field touched, and calls `onSubmit` only
when the form is valid. `isSubmitting` is `true` for as long as the promise `onSubmit` returns
is pending. A `<form>` whose submit event is not prevented also lets the browser submit and
reload the page; an `onSubmit` that starts the save without returning it ends `isSubmitting`
while the request is still in flight, so the button unlocks and a second click saves twice.

## Bad

```tsx
declare function saveProfile(value: { displayName: string }): Promise<void>;

function ProfileForm() {
  const form = useForm({
    defaultValues: { displayName: "" },
    onSubmit: ({ value }) => {
      void saveProfile(value); // not returned: isSubmitting is already false
    },
  });
  return (
    <form onSubmit={() => form.handleSubmit()}>
      <form.Subscribe selector={(state) => state.isSubmitting}>
        {(isSubmitting) => <button type="submit" disabled={isSubmitting}>Save</button>}
      </form.Subscribe>
    </form>
  );
}
```

Run on 1.33.6: with an `onSubmit` that does not return its promise, `isSubmitting` read while the
save is running is `false`.

## Good

```tsx
declare function saveProfile(value: { displayName: string }): Promise<void>;

function ProfileForm() {
  const form = useForm({
    defaultValues: { displayName: "" },
    onSubmit: async ({ value }) => {
      await saveProfile(value);
    },
  });
  return (
    <form
      onSubmit={(e) => {
        e.preventDefault();
        e.stopPropagation();
        void form.handleSubmit();
      }}
    >
      <form.Subscribe selector={(state) => state.isSubmitting}>
        {(isSubmitting) => <button type="submit" disabled={isSubmitting}>Save</button>}
      </form.Subscribe>
    </form>
  );
}
```

## Notes

- An `onSubmit` that throws makes `handleSubmit()` reject (`../api-form.md § Methods`): catch
  expected failures inside `onSubmit` (`submit-server-errors.md`), or the `void` above leaves an
  unhandled rejection.
- `isSubmitSuccessful` only says `onSubmit` did not throw (`../api-form.md § Form state`); after
  storing server errors it is still `true`, so it is not a "saved" signal.
- Several submit buttons pass their intent with `onSubmitMeta` and `form.handleSubmit({ … })`
  (`../api-form.md § Options`).
- Which state disables the button (`isSubmitting` or a mutation's `isPending`) is decided once per
  screen by `react-form` (`../../../react-form/references/submission-owner.md`).
- For a button blocked by `!canSubmit`, the docs recommend `aria-disabled` over `disabled`,
  because a disabled button is not accessible.
