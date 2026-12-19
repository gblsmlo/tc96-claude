---
id: TSF-STATE-02
title: React to a field change with listeners, not an effect over the values
since: "1.0"
docs:
  - https://tanstack.com/form/latest/docs/framework/react/guides/listeners
  - https://tanstack.com/form/latest/docs/reference/interfaces/FieldListeners
---

# React to a field change with listeners, not an effect over the values

Clearing `province` when `country` changes, or saving a draft after edits, is a reaction to a user
event. A `useEffect` over subscribed values runs after the render that already showed the stale
pair, runs again for changes the user did not make (a `reset`, loaded defaults), and needs a
subscription the component would not otherwise have. A field's `listeners.onChange` runs once per
change of that field, with the new value, before the next render.

## Bad

```tsx
import { useEffect } from "react";

function AddressForm() {
  const form = useForm({ defaultValues: { country: "", province: "" } });
  const country = useSelector(form.store, (state) => state.values.country);
  useEffect(() => {
    form.setFieldValue("province", "");
  }, [country, form]);
  return (
    <form.Field name="country">
      {(field) => <input value={field.state.value} onChange={(e) => field.handleChange(e.target.value)} />}
    </form.Field>
  );
}
```

The effect also runs on mount, wiping a `province` that came with the loaded record.

## Good

```tsx
function AddressForm() {
  const form = useForm({ defaultValues: { country: "", province: "" } });
  return (
    <form.Field
      name="country"
      listeners={{ onChange: () => form.setFieldValue("province", "") }}
    >
      {(field) => <input value={field.state.value} onChange={(e) => field.handleChange(e.target.value)} />}
    </form.Field>
  );
}
```

## Notes

- Field listeners: `onChange`, `onBlur`, `onMount`, `onUnmount`, `onSubmit`, with
  `onChangeDebounceMs` and `onBlurDebounceMs`. Form-level `listeners` add `onMount` and `onSubmit`
  and receive `onChange` / `onBlur` of every field, with `fieldApi` naming which one
  (`../api-field.md § Listeners`).
- An autosave is a form-level `listeners.onChange` with `onChangeDebounceMs`; what it calls (a
  mutation) and how it reports progress are `tanstack-query`'s and `react-form`'s.
- A listener changes values; a check that compares fields is a validator
  (`field-linked-fields.md`).
- `form.setFieldValue` runs the target field's own listeners too (`../api-form.md § Methods`);
  pass `{ dontRunListeners: true }` to break a loop between two listening fields.
- Field listeners exist in every 1.x; their debounce options since 1.4; form-level listeners since
  1.7.
