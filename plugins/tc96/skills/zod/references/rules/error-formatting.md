---
id: ZOD-ERROR-02
title: Format errors with flattenError, treeifyError or prettifyError
since: "4.0"
docs:
  - https://zod.dev/error-formatting
---

# Format errors with flattenError, treeifyError or prettifyError

A `ZodError` holds a flat `issues` array; most consumers want it shaped. Zod 4 ships three
top-level helpers for that. The `.format()` and `.flatten()` methods on `ZodError` are deprecated
in favour of these functions, and hand-written reducers over `issues` tend to drop nested paths.

| Helper | Shape | Use for |
| --- | --- | --- |
| `z.flattenError(err)` | `{ formErrors: string[], fieldErrors: { [key]: string[] } }` | One-level forms |
| `z.treeifyError(err)` | `{ errors: string[], properties?: {…}, items?: […] }` | Nested objects, arrays |
| `z.prettifyError(err)` | multi-line string | Logs, CLI output, dev tooling |

## Bad

```ts
declare const err: z.ZodError<{ email: string }>;

const legacy = err.format();   // @deprecated in 4.x: use z.treeifyError(err)
const legacyFlat = err.flatten(); // @deprecated: z.flattenError(err) gives the same shape

const byField: Record<string, string> = {};
for (const issue of err.issues) byField[String(issue.path[0])] = issue.message; // keeps last only
```

The reducer keeps one message per top-level key and loses where a nested error came from.

## Good

```ts
const orderSchema = z.object({
  sku: z.string().min(3),
  qty: z.number().int().positive(),
  shipTo: z.object({ zip: z.string().regex(/^\d{5}$/) }),
});

declare const body: unknown;
const r = orderSchema.safeParse(body);
if (!r.success) {
  const flat = z.flattenError(r.error);      // flat.fieldErrors.sku?.[0]
  const tree = z.treeifyError(r.error);      // tree.properties?.shipTo?.properties?.zip?.errors
  console.error(z.prettifyError(r.error));
}
```

Each helper keeps every message and is typed from the schema, so `fieldErrors.sku` and
`properties.shipTo` autocomplete.

## Real output (4.6.7)

Input: `{ sku: "a", qty: 0, shipTo: { zip: "abc" } }`.

```json
{
  "formErrors": [],
  "fieldErrors": {
    "sku": ["Too small: expected string to have >=3 characters"],
    "qty": ["Too small: expected number to be >0"],
    "shipTo": ["Invalid string: must match pattern /^\\d{5}$/"]
  }
}
```

`flattenError` files the nested `shipTo.zip` issue under `shipTo`; `treeifyError` keeps the depth:

```json
{
  "errors": [],
  "properties": {
    "sku": { "errors": ["Too small: expected string to have >=3 characters"] },
    "qty": { "errors": ["Too small: expected number to be >0"] },
    "shipTo": { "errors": [], "properties": { "zip": { "errors": ["Invalid string: must match pattern /^\\d{5}$/"] } } }
  }
}
```

`prettifyError`:

```text
✖ Too small: expected string to have >=3 characters
  → at sku
✖ Too small: expected number to be >0
  → at qty
✖ Invalid string: must match pattern /^\d{5}$/
  → at shipTo.zip
```

## Notes

- Both helpers take an optional mapper, e.g. `z.flattenError(err, (iss) => iss.code)`, to collect
  codes instead of messages.
- Issues with `path: []` (object-level refines without `path`) go to `formErrors` / the root
  `errors`.
- `z.formatError()` also exists but the docs mark it deprecated; use `z.treeifyError()`.
- `prettifyError` output contains messages and paths only, but messages can quote patterns or
  allowed values; still treat it as log data, not client output (ZOD-ERROR-03 (error-no-raw-input.md)).
