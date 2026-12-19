---
id: TSF-VAL-02
title: Parse the values in onSubmit to get the schema's output
since: "1.0"
docs:
  - https://tanstack.com/form/latest/docs/framework/react/guides/submission-handling
  - https://tanstack.com/form/latest/docs/framework/react/guides/validation
---

# Parse the values in onSubmit to get the schema's output

A schema used as a validator only says valid or invalid. TanStack Form keeps the values as typed
and hands `onSubmit` the input, never the schema's output: a `.transform()`, a `.default()` or a
codec has not run. Code that treats `value` as the parsed type sends strings where numbers were
meant. Parse `value` with the same schema inside `onSubmit` and use the result.

## Bad

```tsx
const productSchema = z.object({
  name: z.string().trim().min(1),
  price: z.string().regex(/^\d+(\.\d{1,2})?$/).transform((text) => Math.round(Number(text) * 100)),
});

type Product = z.output<typeof productSchema>;

declare function saveProduct(product: Product): Promise<void>;

const emptyProduct: z.input<typeof productSchema> = { name: "", price: "" };

function ProductForm() {
  const form = useForm({
    defaultValues: emptyProduct,
    validators: { onSubmit: productSchema },
    onSubmit: async ({ value }) => saveProduct(value as unknown as Product),
  });
  return null;
}
```

Run on 1.33.6: `onSubmit` receives `{ price: "12.5" }`, so the server gets a string and an
untrimmed name.

## Good

```tsx
const productSchema = z.object({
  name: z.string().trim().min(1),
  price: z.string().regex(/^\d+(\.\d{1,2})?$/).transform((text) => Math.round(Number(text) * 100)),
});

type Product = z.output<typeof productSchema>;

declare function saveProduct(product: Product): Promise<void>;

const emptyProduct: z.input<typeof productSchema> = { name: "", price: "" };

function ProductForm() {
  const form = useForm({
    defaultValues: emptyProduct,
    validators: { onSubmit: productSchema },
    onSubmit: async ({ value }) => {
      const product = productSchema.parse(value);
      await saveProduct(product);
    },
  });
  return null;
}
```

`onSubmit` only runs after the validators passed, so `parse` here does not throw for this
schema; `product.price` is `1250` for `"12.5"`.

## Notes

- The form's values type is `z.input`; what leaves `onSubmit` is `z.output`
  (`../../../zod/references/rules/parse-infer-types.md`). Where transforms run in a schema:
  `../../../zod/references/codecs-and-transforms.md § The value pipeline`.
- A schema with an async refine needs `parseAsync` here
  (`../../../zod/references/rules/parse-async-schemas.md`).
- Values go to the server as the schema's output; the server still parses them at its own
  boundary (`../../../zod/references/rules/parse-at-boundary.md`).
