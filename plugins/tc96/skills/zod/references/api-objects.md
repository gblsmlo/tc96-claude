---
description: Import paths, objects, collections, enums, unions, modifiers, parse methods and type helpers of zod 4, with the version each arrived in.
docs:
  - https://zod.dev/api
  - https://zod.dev/basics
  - https://zod.dev/codecs
  - https://zod.dev/packages/mini
  - https://zod.dev/v4/versioning
---

# API: objects, unions, modifiers and parsing

Scope: the composition API of `zod` 4.6.7 that app code uses: import paths, objects, collections,
enums and unions, modifiers, parse methods and type helpers. "Since" is the first 4.x minor whose
published types contain the API (checked against 4.0.0 ... 4.6.0 on npm); no version means 4.0.
Primitives, string formats, numbers and special-purpose schemas: `api-schemas.md`.

## Import paths

| Path | What you get | Note |
| --- | --- | --- |
| `"zod"` | Zod 4 classic API (chained methods) | Default for app code. Loads the English locale. |
| `"zod/v4"` | Same as `"zod"` | Kept forever for code written during the 3 to 4 migration. |
| `"zod/mini"` | Zod Mini: functional API, `.check(z.minLength(2))` instead of `.min(2)` | When to use it and its missing locale: `rules/perf-zod-mini.md`. |
| `"zod/v4/core"` | `$ZodType`, `$ZodIssue`, `$ZodError` and other shared building blocks | For libraries that accept both classic and Mini schemas. |
| `"zod/v3"` | The Zod 3 API, still shipped inside the 4.x package | Only for code that has not migrated. |
| `"zod/locales"` | Locale error maps (`en`, `pt`, `es`, ...) | Same objects as `z.locales`. |
| `"zod/compile"` | Side-effect import with no exports | What it compiles and where not to use it: `rules/perf-compile.md`. |

```ts
import { z } from "zod";
import * as zm from "zod/mini";
import type * as core from "zod/v4/core";

const nameSchema = z.string().min(2);
const nameMiniSchema = zm.string().check(zm.minLength(2));

// Library code can accept both flavours through the core type.
function describeSchema(schema: core.$ZodType): string {
  return schema._zod.def.type;
}
describeSchema(nameSchema);
describeSchema(nameMiniSchema);
```

## Objects

Which unknown-key policy to pick: `rules/schema-unknown-keys.md`. What replaces `.merge()`,
`.passthrough()` and `.deepPartial()`: `rules/migrate-object-api.md`.

| API | What it does | Note / since |
| --- | --- | --- |
| `z.object(shape)` | Object; unknown keys are stripped from the output | |
| `z.strictObject(shape)` | Unknown keys give `unrecognized_keys` | |
| `z.looseObject(shape)` | Unknown keys are kept | |
| `.shape` | The shape object, e.g. `User.shape.email` | |
| `.keyof()` | `z.enum` of the keys | |
| `.extend(shape)` | New object with keys added or replaced | Keeps refinements of the base in 4.6.7. |
| `.safeExtend(shape)` | Like `.extend`, but a key's new type must be assignable to its old one | 4.1 |
| `.pick({ k: true })` `.omit({ k: true })` | Keep / drop keys | Throws at build time if the object has refinements. |
| `.partial()` `.partial({ k: true })` | Keys become optional | Throws if the object has refinements. |
| `.exactPartial()` | Keys become `exactOptional` | 4.5 |
| `.required()` `.required({ k: true })` | Keys become `nonoptional` | |
| `.catchall(S)` | Unknown keys are validated with `S` | |
| `.strict()` `.loose()` `.strip()` | Switch the unknown-key policy | |
| `z.deepPartial(S)` | Every nested object's keys become optional | 4.5 |

```ts
const addressSchema = z.object({ street: z.string(), city: z.string(), zip: z.string() });
const customerSchema = z.strictObject({
  id: z.uuid(),
  email: z.email(),
  billing: addressSchema,
  shipping: addressSchema.optional(),
});
const customerPatchSchema = customerSchema.omit({ id: true }).partial();
const customerWithTierSchema = customerSchema.safeExtend({ tier: z.enum(["free", "pro"]) });
type CustomerPatch = z.infer<typeof customerPatchSchema>;
```

## Collections

| API | What it does | Note / since |
| --- | --- | --- |
| `z.array(S)` / `S.array()` | Array; `.min` `.max` `.length` `.nonempty` | |
| `z.tuple([A, B], Rest?)` | Fixed positions, optional rest | |
| `z.set(S)` `z.map(K, V)` | `Set` / `Map` | `.min` `.max` `.size` on sets. |
| `z.record(K, V)` | Object with keys from `K` | A key that fails `K` gives `invalid_key`. What an enum key requires: `rules/schema-record-keys.md`. |
| `z.partialRecord(K, V)` | Like `z.record`, but enum keys are optional | |
| `z.looseRecord(K, V)` | Keys that fail `K` pass through unchecked | 4.2 |

## Enums, literals, unions

| API | What it does | Note / since |
| --- | --- | --- |
| `z.enum(["a", "b"])` | One of the strings; also takes a TS enum object | `.enum`, `.options`, `.extract([...])`, `.exclude([...])`. What replaces `z.nativeEnum`: `rules/migrate-enum.md`. |
| `z.literal("paid")` `z.literal(["a", 1])` | Exact value(s) | |
| `z.union([A, B])` / `A.or(B)` | First option that matches wins | |
| `z.discriminatedUnion("kind", [...])` | Union picked by a literal key | When to use it and the issues it gives: `rules/schema-discriminated-union.md`. |
| `z.intersection(A, B)` / `A.and(B)` | Both must match | Prefer `.extend` for objects. |

## Modifiers

Which of optional, nullable, default, prefault or catch to pick, with the result for each input:
`rules/schema-optional-default.md`.

| API | What it does | Note / since |
| --- | --- | --- |
| `.optional()` | Accepts `undefined` and a missing key | |
| `.exactOptional()` | Key may be missing, but an explicit `undefined` fails | 4.3 |
| `.nullable()` `.nullish()` | Accept `null` / `null` or `undefined` | |
| `.nonoptional()` | Rejects `undefined` again | |
| `.default(v)` | On `undefined`, return `v` without parsing it | |
| `.prefault(v)` | On `undefined`, parse `v` as the input | |
| `.catch(v)` | On any failure, return `v` | |
| `.readonly()` | Freezes the output, `Readonly<T>` type | |
| `.brand<"UserId">()` | Nominal type tag, no runtime effect | Since 4.3, a second type argument picks `"in"`, `"out"` (default) or `"inout"` (the docs say 4.2; the published types first have it in 4.3.0). Usage: `rules/pattern-branded-ids.md`. |
| `.transform(fn)` `.pipe(S)` `z.preprocess(fn, S)` | Change or re-validate the value | Which one to pick: `rules/refine-choose-tool.md`. |
| `.refine(fn, params)` `.superRefine(fn)` `.check(...)` | Custom checks | Which one to pick: `rules/refine-choose-tool.md`. |
| `.meta(obj)` `.describe(text)` `.register(reg, meta)` | Metadata | Members and behaviour: `metadata.md § Metadata APIs`. |

## Parsing and related methods

All of these exist on every classic schema in 4.6.7. Most also exist as top-level functions
(`z.parse(schema, data)`, `z.safeParse(...)`, `z.encode(...)`, `z.decode(...)`). When to use
`safeParse` over `parse`: `rules/parse-safeparse-untrusted.md`.

| Method | Returns | Note / since |
| --- | --- | --- |
| `.parse(data)` | Output, or throws `ZodError` | |
| `.safeParse(data)` | `{ success: true, data } \| { success: false, error }` | |
| `.parseAsync(data)` | `Promise<Output>` | When a schema needs it: `rules/parse-async-schemas.md`. |
| `.safeParseAsync(data)` / `.spa(data)` | `Promise` of the safe result | `.spa` is an alias. |
| `.validate(data)` | `boolean`, typed as `data is Input` | Checks without building the output. 4.6; not on the docs pages listed above. |
| `.validateAsync(data)` | `Promise<boolean>` | 4.6 |
| `.decode(input)` `.encode(output)` | Run forward / backward, typed input | Methods 4.2; top-level `z.decode` / `z.encode` 4.1. |
| `.safeDecode` `.safeEncode` and `...Async` variants | Safe results | 4.2 |
| `z.compile(schema)` | A clone that tries a generated fast path first | 4.5. Options and limits: `rules/perf-compile.md`. |

Parse methods take a second argument: `{ error, reportInput, jitless }`. What `reportInput` adds
and why to leave it off: `rules/error-no-raw-input.md`.

```ts
const invoiceSchema = z.object({ id: z.string(), totalCents: z.int().nonnegative() });
declare const body: unknown;

const result = invoiceSchema.safeParse(body);
if (!result.success) {
  console.error(z.prettifyError(result.error));
} else {
  const invoice: z.infer<typeof invoiceSchema> = result.data;
  console.log(invoice.totalCents);
}
```

## Type helpers

How `z.infer`, `z.input` and `z.output` differ, with examples: `rules/parse-infer-types.md`.

| API | What it gives | Note / since |
| --- | --- | --- |
| `z.infer<typeof S>` / `z.output<typeof S>` | Output type | |
| `z.input<typeof S>` | Input type (before transforms, defaults, coercion) | |
| `z.input(S)` `z.output(S)` (runtime) | A copy of the schema reduced to its input / output side | 4.5 |
| `z.ZodType<Out, In>` | Base type for "any schema" parameters | |
