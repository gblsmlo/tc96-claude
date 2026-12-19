---
id: ZOD-SCHEMA-06
title: Know that z.record with enum keys requires every key
since: "4.0"
docs:
  - https://zod.dev/api#records
  - https://zod.dev/api#zlooserecord
---

# Know that z.record with enum keys requires every key

`z.record(keySchema, valueSchema)` takes two arguments in Zod 4. When the key schema is a
`z.enum` (or a union of literals), the record is exhaustive: the inferred type is
`Record<"en" | "pt", string>` and parsing fails if any key is missing. Keys outside the enum fail
with `unrecognized_keys`. Zod 3 made enum keys optional, so code ported from it can start
rejecting partial objects. Use `z.partialRecord()` when only some keys are expected.

## Bad

```ts
const localeSchema = z.enum(["en", "pt", "es"]);

// @ts-expect-error z.record needs a key schema and a value schema
const labelsSchema = z.record(z.string());

const translationsSchema = z.record(localeSchema, z.string());
const r = translationsSchema.safeParse({ en: "Save", pt: "Salvar" });
// fails: path ["es"], "Invalid input: expected string, received undefined"
```

The one-argument form does not compile, and a partial translation map is rejected at runtime.

## Good

```ts
const localeSchema = z.enum(["en", "pt", "es"]);

const labelsSchema = z.record(z.string(), z.string()); // any string key

const translationsSchema = z.partialRecord(localeSchema, z.string());
type Translations = z.infer<typeof translationsSchema>; // { en?: string; pt?: string; es?: string }

const r = translationsSchema.safeParse({ en: "Save", pt: "Salvar" }); // success
const bad = translationsSchema.safeParse({ en: "Save", fr: "Enregistrer" }); // fails: Unrecognized key: "fr"
```

`partialRecord` drops the exhaustiveness check but still limits keys to the enum.

## Notes

- Keep `z.record(localeSchema, ...)` when every key really is required, such as a price per currency
  that must be complete; the type then forces callers to fill all keys.
- `z.looseRecord(keySchema, valueSchema)` passes keys that do not match the key schema through
  instead of failing.
- The single-argument form `z.record(valueSchema)` is removed from the types in Zod 4; 4.6.7
  still accepts it at runtime. Pass the key schema; the migration is in ZOD-MIGRATE-06
  (migrate-silent-changes.md).
