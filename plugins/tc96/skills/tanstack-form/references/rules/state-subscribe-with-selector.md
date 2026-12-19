---
id: TSF-STATE-01
title: Read form state through form.Subscribe or useSelector with a selector
since: "1.33.1"
docs:
  - https://tanstack.com/form/latest/docs/framework/react/guides/reactivity
  - https://tanstack.com/form/latest/docs/framework/react/reference/functions/useSelector
---

# Read form state through form.Subscribe or useSelector with a selector

Typing into a TanStack Form field does not re-render the component that called `useForm`. Reading
`form.state.values.x` or `form.state.canSubmit` in that component's body shows the value of the
last render, so a submit button or a preview built from it goes stale. Subscribe to exactly the
slice that is shown: `form.Subscribe` re-renders only its children, `useSelector(form.store,
selector)` re-renders the whole component when the selected value changes.

## Bad

```tsx
function TransferForm() {
  const form = useForm({ defaultValues: { amount: 0, note: "" } });
  return (
    <form>
      <form.Field name="amount">
        {(field) => <input type="number" value={field.state.value} onChange={(e) => field.handleChange(e.target.valueAsNumber)} />}
      </form.Field>
      <p>You will send {form.state.values.amount}</p>
      <button type="submit" disabled={!form.state.canSubmit}>Send</button>
    </form>
  );
}
```

Run on 1.33.6: after typing, the text read from `form.state` still shows the default value.

## Good

```tsx
function TransferForm() {
  const form = useForm({ defaultValues: { amount: 0, note: "" } });
  const amount = useSelector(form.store, (state) => state.values.amount);
  return (
    <form>
      <form.Field name="amount">
        {(field) => <input type="number" value={field.state.value} onChange={(e) => field.handleChange(e.target.valueAsNumber)} />}
      </form.Field>
      <p>You will send {amount}</p>
      <form.Subscribe selector={(state) => !state.canSubmit || state.isSubmitting}>
        {(blocked) => <button type="submit" aria-disabled={blocked}>Send</button>}
      </form.Subscribe>
    </form>
  );
}
```

## Notes

- Inside a `form.Field` render function, `field.state` is already reactive; no subscription is
  needed there. A field component reached through `useFieldContext` lives outside that function
  and reads meta with `useSelector(field.store, (state) => state.meta.errors)`, as the docs direct
  (`../composition.md § Pre-bound field components`).
- Always pass a selector. `useSelector(form.store)` without one re-renders on every change of any
  field.
- `useSelector` is exported from 1.33.1. Before it, the same call is `useStore(form.store,
  selector)`; from 1.33.1 `useStore` is a deprecated alias.
- The selected value is compared with `===` (`@tanstack/react-store` 0.11.4). A selector that
  builds a new array or object (`(s) => [s.canSubmit, s.isSubmitting]`, as the docs show) re-renders
  on every change of any field; select a primitive, or pass `{ compare }` as the third argument of
  `useSelector`.
- Whether the button shows `isSubmitting` or a mutation's `isPending` is `react-form`'s decision
  (`../../../react-form/references/submission-owner.md`).
