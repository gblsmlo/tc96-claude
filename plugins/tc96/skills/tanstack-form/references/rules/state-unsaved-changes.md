---
id: TSF-STATE-03
title: Use isDefaultValue, not isDirty, for unsaved changes
since: "1.0"
docs:
  - https://tanstack.com/form/latest/docs/framework/react/guides/basic-concepts
  - https://tanstack.com/form/latest/docs/reference/interfaces/FormState
---

# Use isDefaultValue, not isDirty, for unsaved changes

TanStack Form's `isDirty` is persistent: it turns `true` on the first change and stays `true` when
the user types the original value back. An "unsaved changes" prompt or a "Save" button gated on
`isDirty` keeps nagging after the user undid every edit. `isDefaultValue` (field and form) compares
the current values with the defaults, which is what "has unsaved changes" means.

## Bad

```tsx
function ProfileFooter() {
  const form = useForm({ defaultValues: { displayName: "Ana" } });
  return (
    <form.Subscribe selector={(state) => state.isDirty}>
      {(isDirty) => (isDirty ? <p>You have unsaved changes</p> : null)}
    </form.Subscribe>
  );
}
```

Run on 1.33.6: changing `Ana` to `Bea` and back to `Ana` leaves `isDirty: true`.

## Good

```tsx
function ProfileFooter() {
  const form = useForm({ defaultValues: { displayName: "Ana" } });
  return (
    <form.Subscribe selector={(state) => !state.isDefaultValue}>
      {(hasChanges) => (hasChanges ? <p>You have unsaved changes</p> : null)}
    </form.Subscribe>
  );
}
```

Same steps: `isDefaultValue` is `true` again, so the notice disappears.

## Notes

| Flag | `true` when |
| --- | --- |
| `isTouched` | the field was changed or blurred (a submit touches every field) |
| `isBlurred` | the field lost focus at least once |
| `isDirty` | the value was changed at least once, even if changed back |
| `isPristine` | the value was never changed (`!isDirty`) |
| `isDefaultValue` | the value equals the default now |

- After a successful save, `form.reset(saved)` makes the saved values the new defaults, so
  `isDefaultValue` is `true` again (`submit-reset.md`).
- Blocking navigation while there are changes is the router's (`tanstack-router`); this rule
  only gives it the flag.
