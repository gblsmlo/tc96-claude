---
id: RHF-STATE-10
title: Remove a field from the form state when a condition hides it
since: "7.0"
docs:
  - https://react-hook-form.com/docs/useform/unregister
  - https://react-hook-form.com/docs/useform/resetfield
---

# Remove a field from the form state when a condition hides it

With the default `shouldUnregister: false`, a field that unmounts keeps its
value. The user ticks "gift", types a message, unticks it, and the message
still travels in the submit. `unregister` removes the value when the field
leaves the screen; `resetField` puts it back to its default when it should
stay registered. The input must be unmounted too, or `register` adds it back
on the next render.

## Bad

```tsx
type Order = { gift: boolean; giftMessage: string };

function GiftMessage() {
  const { register, control } = useFormContext<Order>();
  const gift = useWatch({ control, name: "gift" });
  return gift ? <textarea {...register("giftMessage")} /> : null;
}
```

## Good

```tsx
type Order = { gift: boolean; giftMessage: string };

function GiftMessage() {
  const { register, unregister, control } = useFormContext<Order>();
  const gift = useWatch({ control, name: "gift" });
  useEffect(() => {
    if (!gift) unregister("giftMessage");
  }, [gift, unregister]);
  return gift ? <textarea {...register("giftMessage")} /> : null;
}
```

## Notes

- The schema must stop requiring the field too (`state-condition-in-schema.md`).
- Why not `shouldUnregister: true` on the field: `state-field-shouldunregister.md`.
