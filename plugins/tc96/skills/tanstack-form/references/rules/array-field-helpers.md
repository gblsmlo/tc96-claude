---
id: TSF-ARRAY-01
title: Edit lists through an array field and a sub-field per item
since: "1.0"
docs:
  - https://tanstack.com/form/latest/docs/framework/react/guides/arrays
  - https://tanstack.com/form/latest/docs/reference/classes/FieldApi
---

# Edit lists through an array field and a sub-field per item

A list of rows is one field with `mode="array"`, changed only through its helpers (`pushValue`,
`removeValue`, `insertValue`, `moveValue`, `swapValues`, `replaceValue`, `clearValues`). Each
item's inputs are their own `form.Field`, named by path (`` `lines[${i}].qty` ``). Rebuilding the
array with `handleChange([...])` from an item's input replaces the whole list on every keystroke,
and an array field does not re-render when a value inside an item changes, so values read from
the array field's state go stale.

## Bad

```tsx
type InvoiceLine = { sku: string; qty: number };

const emptyLines: { lines: InvoiceLine[] } = { lines: [{ sku: "", qty: 1 }] };

function InvoiceLines() {
  const form = useForm({ defaultValues: emptyLines });
  return (
    <form.Field name="lines">
      {(linesField) =>
        linesField.state.value.map((line, i) => (
          <input
            key={i}
            value={line.sku}
            onChange={(e) =>
              linesField.handleChange(linesField.state.value.map((l, j) => (j === i ? { ...l, sku: e.target.value } : l)))
            }
          />
        ))
      }
    </form.Field>
  );
}
```

Each keystroke replaces `lines`, and no item has a field of its own, so per-item validation and
errors have nowhere to live.

## Good

```tsx
type InvoiceLine = { sku: string; qty: number };

const emptyLines: { lines: InvoiceLine[] } = { lines: [{ sku: "", qty: 1 }] };

function InvoiceLines() {
  const form = useForm({ defaultValues: emptyLines });
  return (
    <form.Field name="lines" mode="array">
      {(linesField) => (
        <>
          {linesField.state.value.map((_, i) => (
            <div key={i}>
              <form.Field name={`lines[${i}].sku`}>
                {(field) => <input value={field.state.value} onBlur={field.handleBlur} onChange={(e) => field.handleChange(e.target.value)} />}
              </form.Field>
              <button type="button" onClick={() => linesField.removeValue(i)}>Remove</button>
            </div>
          ))}
          <button type="button" onClick={() => linesField.pushValue({ sku: "", qty: 1 })}>Add line</button>
        </>
      )}
    </form.Field>
  );
}
```

## Notes

- Seen on 1.33.6: typing in `lines[0].sku` did not re-render the array field's render function;
  `pushValue` did. Anything that shows an item's value (a line total) reads it from that item's
  `form.Field` or from `form.Subscribe`, never from the array field's `state.value`.
- `key={i}` follows the docs: field state is keyed by path, so after `removeValue(1)` the item
  that was at index 2 is now `lines[1]` with its own value. Local state inside an item component
  does not move with it; keep item state in the form.
- Buttons inside a `<form>` that add or remove rows are `type="button"`, or they submit it.
- Seen on 1.33.6: a form schema's issue for the list (`.min(2)`) lands on the `lines` field and
  an item's issue on `lines[0].sku` (`../validation.md § Standard Schema`).
- The same helpers exist on the form for code outside the field: `form.pushFieldValue("lines",
  …)` and the rest (`../api-form.md § Methods`).
