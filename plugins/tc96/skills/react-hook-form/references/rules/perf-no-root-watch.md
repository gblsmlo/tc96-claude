---
id: RHF-PERF-01
title: Read a value for rendering with useWatch in the smallest component, not watch at the root
since: "7.0"
docs:
  - https://react-hook-form.com/docs/useform/watch
  - https://react-hook-form.com/docs/usewatch
---

# Read a value for rendering with useWatch in the smallest component, not watch at the root

`watch` re-renders the component that called `useForm`, which is the whole
form, on every change of what it watches; `watch()` with no argument watches
everything. The docs point to `useWatch` when that costs: it re-renders only
the component that calls it.

## Bad

```tsx
type Order = { items: { price: number; qty: number }[]; notes: string };

function OrderForm() {
  const { register, watch } = useForm<Order>({ defaultValues: { items: [{ price: 0, qty: 1 }], notes: "" } });
  const values = watch();
  const total = values.items.reduce((sum, i) => sum + i.price * i.qty, 0);
  return (
    <form>
      <textarea {...register("notes")} />
      <strong>{total}</strong>
    </form>
  );
}
```

Each letter typed in `notes` re-renders the whole form.

## Good

```tsx
type Order = { items: { price: number; qty: number }[]; notes: string };

function OrderTotal({ control }: { control: Control<Order> }) {
  const total = useWatch({
    control,
    name: "items",
    compute: (items) => items.reduce((sum, i) => sum + i.price * i.qty, 0),
  });
  return <strong>{total}</strong>;
}

function OrderForm() {
  const { register, control } = useForm<Order>({ defaultValues: { items: [{ price: 0, qty: 1 }], notes: "" } });
  return (
    <form>
      <textarea {...register("notes")} />
      <OrderTotal control={control} />
    </form>
  );
}
```

Only `OrderTotal` re-renders, and with `compute` (7.61.0) only when the
total changes.

## Notes

- `watch("name")` in a small form is acceptable; the rule is about large
  components and the no-argument form.
- Under the React Compiler, `watch` results can be memoized stale
  (`../reading-state.md § Which read to use`).
- Measure before and after (`../reading-state.md § When the form renders too often`).
