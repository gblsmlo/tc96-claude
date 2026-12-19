---
description: ".meta, .describe and registries: how metadata attaches to a schema instance and reaches JSON Schema."
docs:
  - https://zod.dev/metadata
---

# Metadata

Scope: attaching metadata to schemas (`.meta`, `.describe`, registries) in zod 4.6.7. A registry
is a map from schema instances to metadata objects. How metadata reaches JSON Schema:
`json-schema.md § z.toJSONSchema`.

## Metadata APIs

| API | What it does | Note |
| --- | --- | --- |
| `.meta(obj)` | Returns a new schema registered in `z.globalRegistry` with `obj` | The original schema has no metadata. |
| `.meta()` | Reads the global metadata of this exact instance | `undefined` if none. |
| `.describe(text)` | Same as `.meta({ description: text })` | Docs prefer `.meta()`. |
| `z.globalRegistry` | The default registry, typed with `GlobalMeta` | Read by `z.toJSONSchema` by default. |
| `z.registry<Meta, Schema?>()` | A separate registry with typed metadata | Second type argument limits which schemas may join. |
| `.register(reg, meta)` | Adds the schema to `reg` and returns the same instance | Unlike `.meta()`, no copy is made. |
| `reg.add(s, meta)` `reg.get(s)` `reg.has(s)` `reg.remove(s)` `reg.clear()` | Registry methods | |
| `z.$output` `z.$input` | Placeholders inside a registry's `Meta` type that resolve to the schema's output / input type | |

`GlobalMeta` declares `id`, `title`, `description` and `deprecated`, and has an index signature, so
other keys (`examples`, `"x-internal"`) are accepted and copied into JSON Schema as they are.

```ts
const moneySchema = z
  .object({ amountCents: z.int().nonnegative(), currency: z.enum(["BRL", "USD"]) })
  .meta({ id: "Money", title: "Money", description: "Amount in minor units" });

const emailSchema = z.email().describe("Primary contact email");

moneySchema.meta();       // { id: "moneySchema", title: "moneySchema", description: "..." }
emailSchema.description;  // "Primary contact email"
```

## Metadata follows the instance

Metadata belongs to one schema instance. In 4.6.7:

| Derived schema | Keeps the metadata? |
| --- | --- |
| Same-type methods: `.min()`, `.refine()`, `.brand()` | Yes |
| Wrappers: `.optional()`, `.nullable()`, `.default()`, `.transform()`, `.pipe()` | No |

The docs say derived schemas have no metadata; runtime shows that same-type methods keep it. Call
`.meta()` last.

```ts
const badSchema = z.string().meta({ description: "Customer note" }).optional();
badSchema.meta(); // undefined: the wrapper has no metadata

const goodSchema = z.string().optional().meta({ description: "Customer note" });
goodSchema.meta(); // { description: "Customer note" }
```

## Typed custom registries

```ts
type FieldUi = { label: string; placeholder?: string; example?: z.$output };
const formUi = z.registry<FieldUi>();

const cpfSchema = z.string().regex(/^\d{11}$/).register(formUi, {
  label: "CPF",
  example: "12345678901",
});

formUi.get(cpfSchema)?.label; // "CPF"
```

To type extra keys on the global registry, augment `GlobalMeta`:

```ts
declare module "zod" {
  interface GlobalMeta {
    examples?: unknown[];
  }
}

const skuSchema = z.string().meta({ title: "SKU", examples: ["SKU-001"] });
```
