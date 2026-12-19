---
id: TSF-SUBMIT-03
title: Reset with form.reset(values) to the saved record, from a type="button"
since: "1.0"
docs:
  - https://tanstack.com/form/latest/docs/framework/react/guides/basic-concepts
  - https://tanstack.com/form/latest/docs/reference/classes/FormApi
---

# Reset with form.reset(values) to the saved record, from a type="button"

`form.reset()` puts back the `defaultValues` the form was created with and clears every flag.
After an edit form saves, those defaults are the record as it was before the save, so a bare
`reset()` shows the old values again and every saved field counts as changed. `form.reset(saved)`
makes the saved values the new defaults. A reset control declared `type="reset"` also triggers the
browser's own form reset, which sets inputs such as `<select>` back to their HTML initial values
behind the form's back.

## Bad

```tsx
type Settings = { theme: "light" | "dark"; locale: string };

declare function saveSettings(value: Settings): Promise<Settings>;

function SettingsForm({ settings }: { settings: Settings }) {
  const form = useForm({
    defaultValues: settings,
    onSubmit: async ({ value }) => {
      await saveSettings(value);
      form.reset(); // back to the values from before the save
    },
  });
  return <button type="reset" onClick={() => form.reset()}>Discard</button>;
}
```

## Good

```tsx
type Settings = { theme: "light" | "dark"; locale: string };

declare function saveSettings(value: Settings): Promise<Settings>;

function SettingsForm({ settings }: { settings: Settings }) {
  const form = useForm({
    defaultValues: settings,
    onSubmit: async ({ value, formApi }) => {
      const saved = await saveSettings(value);
      formApi.reset(saved);
    },
  });
  return <button type="button" onClick={() => form.reset()}>Discard</button>;
}
```

Seen on 1.33.6: after `reset(saved)` the values are `saved`, `isDefaultValue` is `true` and
`isDirty` is `false`; a later `reset()` returns to `saved`, not to the original record.

## Notes

- `form.reset(values, { keepDefaultValues: true })` sets the values without moving the defaults;
  `form.resetField(name)` resets one field's value and meta.
- Whether a successful submit closes the dialog, resets or keeps the values, and that a failed one
  keeps them, is `react-form`'s decision (`REACT-FRM-03`); this rule is how the reset is done once
  that is decided.
- A form whose parent passes a different record remounts through its `key`
  (`core-remote-initial-values.md`); a reset is for the same record.
- When the docs keep `type="reset"`, they call `event.preventDefault()` in its `onClick` before
  `form.reset()`.
