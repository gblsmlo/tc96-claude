---
title: Zod schema
kind: guide
description: "How to shape a Zod schema: unknown keys, unions, coercion, recursion, optional and default, records and JSON text. Read when writing or changing a schema."
version: 1.0.0
origin: tc96-claude
local-changes: []
defines: ZOD-SCHEMA
rules: [SCH]
aliases: []
---

# Zod schema

## Contents

- [ZOD-SCHEMA-01 Choose how each object treats unknown keys](#zod-schema-01-choose-how-each-object-treats-unknown-keys)
- [ZOD-SCHEMA-02 Use z.discriminatedUnion for tagged unions](#zod-schema-02-use-zdiscriminatedunion-for-tagged-unions)
- [ZOD-SCHEMA-03 Avoid z.coerce surprises with strings from env and query params](#zod-schema-03-avoid-zcoerce-surprises-with-strings-from-env-and-query-params)
- [ZOD-SCHEMA-04 Define recursive schemas with getters](#zod-schema-04-define-recursive-schemas-with-getters)
- [ZOD-SCHEMA-05 Pick optional, nullable, default, prefault or catch on purpose](#zod-schema-05-pick-optional-nullable-default-prefault-or-catch-on-purpose)
- [ZOD-SCHEMA-06 Know that z.record with enum keys requires every key](#zod-schema-06-know-that-zrecord-with-enum-keys-requires-every-key)
- [ZOD-SCHEMA-07 Decode JSON text before validating it; z.json() does not parse strings](#zod-schema-07-decode-json-text-before-validating-it-zjson-does-not-parse-strings)

## ZOD-SCHEMA-01 Choose how each object treats unknown keys

- **`ZOD-SCHEMA-01`** Choose the unknown-key policy of each object schema on purpose: an input schema refuses unknown keys with `z.strictObject` (`SCH-06`), `z.looseObject` only for a payload stored or forwarded whole, `z.object` (strip) only for data you consume.

Since: zod 4.0. Docs: https://zod.dev/api#objects

Zod has four behaviours for keys the schema does not declare. `z.object()` drops them from the
output without an error. `z.strictObject()` fails with an `unrecognized_keys` issue.
`z.looseObject()` keeps them in the output untouched. `.catchall(schema)` keeps them and
validates each one against `schema`. The default (strip) is safe for most code, but it hides typos
and extra fields from clients, and it silently deletes data you meant to forward.

| Schema | Unknown key `role: "admin"` | Use for |
| --- | --- | --- |
| `z.object({...})` | removed from output, no error | internal DTOs, most responses you consume |
| `z.strictObject({...})` | error `unrecognized_keys` | request bodies, config files: catch typos and mass-assignment attempts |
| `z.looseObject({...})` | kept as is | third-party payloads you store or forward whole |
| `z.object({...}).catchall(z.string())` | kept, must match `z.string()` | maps of known fields plus typed extras (labels, headers) |

### Bad

```ts
const updateProfileSchema = z.object({ name: z.string(), bio: z.string().max(280) });
declare function saveProfile(userId: string, data: object): Promise<void>;

export async function patchProfile(userId: string, body: unknown) {
  const result = updateProfileSchema.safeParse(body);
  if (!result.success) return 400;
  await saveProfile(userId, body as object); // writes the raw body, including `role`
  return 204;
}
```

Strip only affects `result.data`; passing the raw body on lets `{"role":"admin"}` reach the database.

### Good

```ts
const updateProfileSchema = z.strictObject({ name: z.string(), bio: z.string().max(280) });
type UpdateProfile = z.infer<typeof updateProfileSchema>;
declare function saveProfile(userId: string, data: UpdateProfile): Promise<void>;

export async function patchProfile(userId: string, body: unknown) {
  const result = updateProfileSchema.safeParse(body);
  if (!result.success) return 400; // { role: "admin" } fails: Unrecognized key: "role"
  await saveProfile(userId, result.data);
  return 204;
}
```

Unexpected fields are rejected, and only the parsed, typed object is saved.

### Notes

- Forwarding a webhook to another system: use `z.looseObject` so fields you did not model survive.

  ```ts
  const stripeLikeEventSchema = z.looseObject({ id: z.string(), type: z.string() });
  declare const payload: unknown;
  const event = stripeLikeEventSchema.parse(payload); // other keys stay on `event`
  ```

- `.strict()` and `.loose()` still work on 4.6.7 and are not deprecated; `.passthrough()` is.
  Prefer `z.strictObject()` / `z.looseObject()`. Which object methods are deprecated is decided
  in ZOD-MIGRATE-04.
- Strictness applies to one level. Nested objects need their own `z.strictObject`.

## ZOD-SCHEMA-02 Use z.discriminatedUnion for tagged unions

- **`ZOD-SCHEMA-02`** A union of objects told apart by a literal tag field must be `z.discriminatedUnion(key, options)`, not `z.union()`.

Since: zod 4.0. Docs: https://zod.dev/api#discriminated-unions

When every option of a union is an object with a literal tag field (`type`, `kind`, `status`),
`z.discriminatedUnion(key, options)` reads the tag and validates only the matching option.
`z.union()` tries the options in order. When nothing matches, a plain union reports one
`invalid_union` issue at the root with the errors of every branch nested inside, which is hard to
show to a user or log usefully. It also does more work on large unions.

### Bad

```ts
const cardSchema = z.object({ method: z.literal("card"), last4: z.string().length(4) });
const pixSchema = z.object({ method: z.literal("pix"), key: z.string() });
const paymentSchema = z.union([cardSchema, pixSchema]);

const r = paymentSchema.safeParse({ method: "pix" });
// r.error.issues: [{ code: "invalid_union", path: [], message: "Invalid input",
//   errors: [[...card issues...], [{ path: ["key"], ... }]] }]
```

The real problem (missing `key`) is buried inside nested branch errors at path `[]`.

### Good

```ts
const cardSchema = z.object({ method: z.literal("card"), last4: z.string().length(4) });
const pixSchema = z.object({ method: z.literal("pix"), key: z.string() });
const paymentSchema = z.discriminatedUnion("method", [cardSchema, pixSchema]);

const r = paymentSchema.safeParse({ method: "pix" });
// r.error.issues: [{ code: "invalid_type", path: ["key"],
//   message: "Invalid input: expected string, received undefined" }]

const unknownTag = paymentSchema.safeParse({ method: "boleto" });
// [{ code: "invalid_union", path: ["method"],
//   message: "Invalid discriminator value. Expected 'card' | 'pix'" }]
```

The tag selects the branch, so errors point at the actual field, and a bad tag is reported on the tag.

### Notes

- Outputs above were produced with zod 4.6.7.
- Each option must be an object schema whose discriminator is a literal, enum, `null` or
  `undefined`.
- The inferred type is the same as for `z.union`, so narrowing on `payment.method` works either way.
- `z.union` is still the right tool when the options do not share a tag (for example `z.string()` or `z.number()`).

## ZOD-SCHEMA-03 Avoid z.coerce surprises with strings from env and query params

- **`ZOD-SCHEMA-03`** Never use `z.coerce.boolean()` or a bare `z.coerce.number()` on text from env vars, query strings or form fields; use `z.stringbool()` for flags and check the text before converting it to a number or a date.

Since: zod 4.0. Docs: https://zod.dev/api#coercion, https://zod.dev/api#stringbool, https://zod.dev/v4/changelog#zcoerce-updates

`z.coerce.*` runs the input through the JavaScript constructor (`Boolean()`, `Number()`,
`new Date()`) before validating. That is the JS truthiness rule, not a parser for text, so some
strings convert to values you did not intend. Every non-empty string is truthy, which makes
`"false"` become `true`. Values from env vars, query strings and form fields are strings, so this
bites there most.

Confirmed in zod 4.6.7:

| Call | Input | Result |
| --- | --- | --- |
| `z.coerce.boolean()` | `"false"`, `"0"`, `"no"` | `true` |
| `z.coerce.boolean()` | `""` | `false` |
| `z.stringbool()` | `"false"`, `"0"`, `"no"`, `"off"` | `false` |
| `z.stringbool()` | `"maybe"` | error `invalid_value` |
| `z.coerce.number()` | `""` or `"  "` | `0` (passes) |
| `z.coerce.number()` | `null` | `0` (passes) |
| `z.coerce.number()` | `"abc"`, `undefined` | error `invalid_type`, received `NaN` |
| `z.coerce.date()` | `"not a date"` | error `invalid_type`, received `Invalid Date` |
| `z.coerce.date()` | `null` | `1970-01-01T00:00:00.000Z` (passes) |

### Bad

```ts
const envSchema = z.object({
  FEATURE_BETA: z.coerce.boolean(),
  MAX_RETRIES: z.coerce.number(),
});

const env = envSchema.parse({ FEATURE_BETA: "false", MAX_RETRIES: "" });
// { FEATURE_BETA: true, MAX_RETRIES: 0 }
```

The flag is switched on by `"false"`, and an empty value silently becomes zero retries.

### Good

```ts
const envSchema = z.object({
  FEATURE_BETA: z.stringbool().default(false),
  MAX_RETRIES: z.string().trim().min(1).pipe(z.coerce.number<string>().int().nonnegative()),
});

const env = envSchema.parse({ FEATURE_BETA: "false", MAX_RETRIES: "3" });
// { FEATURE_BETA: false, MAX_RETRIES: 3 }; MAX_RETRIES: "" now fails with too_small
```

`z.stringbool()` maps known words and rejects the rest; checking the string before coercing stops `""` from turning into `0`.

### Notes

- `z.stringbool()` accepts `true 1 yes on y enabled` and `false 0 no off n disabled`,
  case-insensitive by default; both lists are configurable.
- Its input type is `string`. The input type of every `z.coerce.*` schema is `unknown`.
- For dates from text prefer a format check over `z.coerce.date()` so `null` is not read as 1970:
  `z.iso.date()` or `z.iso.datetime()`, then `.transform((s) => new Date(s))` if you need a `Date`.
- `z.coerce.number()` still rejects `NaN`, so `"abc"` fails; only empty and whitespace strings slip through.
- Piping a string schema into a coerce schema needs the input generic, `z.coerce.number<string>()`,
  because the default input type `unknown` does not fit the pipe's `string`.

## ZOD-SCHEMA-04 Define recursive schemas with getters

- **`ZOD-SCHEMA-04`** Define a recursive or mutually referring object schema with a getter on the key, never with a hand-written type and a `z.ZodType<T>` cast.

Since: zod 4.0. Docs: https://zod.dev/api#recursive-objects, https://zod.dev/api#circularity-errors

Zod 4 lets an object refer to itself (or to another schema declared later) through a getter on the
key: `get children() { return z.array(categorySchema); }`. The getter is evaluated lazily, so the
reference works at runtime, and `z.infer` produces the recursive type without a hand-written
interface. Declaring the type by hand and casting the schema to `z.ZodType<T>` is no longer
needed for object trees, and it loses the concrete schema type (no `.shape`, no `.extend`).

### Bad

```ts
interface Category { name: string; children: Category[] }

const categorySchema: z.ZodType<Category> = z.object({
  name: z.string(),
  children: z.lazy(() => z.array(categorySchema)),
});

// @ts-expect-error the annotation hides the object schema, so .shape is gone
categorySchema.shape;
```

The type is written twice and the schema is widened to `ZodType`, losing object methods.

### Good

```ts
const categorySchema = z.object({
  name: z.string(),
  get children() { return z.array(categorySchema); },
});
type Category = z.infer<typeof categorySchema>; // { name: string; children: Category[] }

const userSchema = z.object({ email: z.email(), get posts() { return z.array(postSchema); } });
const postSchema = z.object({ title: z.string(), get author() { return userSchema; } });

const withSlug = categorySchema.extend({ slug: z.string() }); // still a ZodObject
```

The getter defers the lookup, inference stays exact, and mutual recursion works the same way.

### Notes

- If the getter's expression uses the schema inside a callback or value (`.default([])`,
  `.refine(...)`, `.transform(...)`), TypeScript can report TS7023 ("implicitly has return type
  'any'"). Add an explicit return type to the getter:

  ```ts
  const folderSchema = z.object({
    name: z.string(),
    get subfolders(): z.ZodDefault<z.ZodArray<typeof folderSchema>> {
      return z.array(folderSchema).default([]);
    },
  });
  ```

- Plain `.optional()`, `.nullable()`, `z.union([...])` and `.max(n)` inside the getter compiled
  without annotations in 4.6.7.
- `z.lazy()` still exists. The docs now show it only in the illustrative definition of `z.json()`,
  a recursive union with no object to put a getter on. Use it only for that case, and annotate the type yourself.
- Recursive schemas validate recursive data; they do not detect cycles in the input object.

## ZOD-SCHEMA-05 Pick optional, nullable, default, prefault or catch on purpose

- **`ZOD-SCHEMA-05`** Pick `.optional()`, `.nullable()`, `.nullish()`, `.default()`, `.prefault()` or `.catch()` by the inputs the field accepts and the value it yields: `.default(v)` takes an output-type value that is not parsed, `.prefault(v)` an input-type value that is.

Since: zod 4.0. Docs: https://zod.dev/api#defaults, https://zod.dev/api#optionals

These wrappers look alike but accept different inputs and produce different outputs. `.optional()`
allows `undefined`, `.nullable()` allows `null`, `.nullish()` allows both. In Zod 4, `.default(v)`
returns `v` as is when the input is `undefined`; it does not run the inner schema, so `v` must
match the **output** type. `.prefault(v)` feeds `v` through the schema, so `v` must match the
**input** type and transforms and checks run on it. `.catch(v)` replaces any failed parse, not just
`undefined`. Picking the wrong one means `null` slips through, a default skips a transform, or bad
data is hidden.

Confirmed in zod 4.6.7:

| Schema | `undefined` | `null` | invalid value |
| --- | --- | --- | --- |
| `z.string().optional()` | `undefined` | error | error |
| `z.string().nullable()` | error | `null` | error |
| `z.string().nullish()` | `undefined` | `null` | error |
| `z.string().default("x")` | `"x"` (not parsed) | error | error |
| `z.string().min(10).default("x")` | `"x"` (passes, `.min` skipped) | error | error |
| `z.string().min(10).prefault("x")` | error `too_small` (parsed) | error | error |
| `z.number().catch(0)` | `0` | `0` | `0` |

### Bad

```ts
const settingsSchema = z.object({
  // the default is an input-shaped string, but .default() wants the output (string[])
  // @ts-expect-error default must match the output type
  tags: z.string().transform((s) => s.split(",")).default("general"),
  pageSize: z.number().int().catch(20), // hides a client sending "abc"
});
```

The `.default` does not compile, and `.catch` turns a client bug into a silent fallback.

### Good

```ts
const settingsSchema = z.object({
  tags: z.string().transform((s) => s.split(",")).prefault("general"), // parsed: ["general"]
  pageSize: z.number().int().min(1).max(100).default(20),
  nickname: z.string().nullish(), // the client may send null or omit it
});

type SettingsInput = z.input<typeof settingsSchema>;
// { tags?: string | undefined; pageSize?: number | undefined; nickname?: string | null | undefined }
```

`.prefault` runs the transform on the fallback, `.default` gives a ready output value, and invalid input still fails.

### Notes

- What `.default()` did in Zod 3 and how code written for it changes: ZOD-MIGRATE-06.
- `.default()` reacts only to `undefined`. To default a `null` too, use `.nullish()` and map it in a `.transform`.
- `.catch()` fits values where a fallback is truly fine (a stale cached preference), not request bodies.
- `.exactOptional()` makes a key omissible but rejects an explicit `undefined`.

## ZOD-SCHEMA-06 Know that z.record with enum keys requires every key

- **`ZOD-SCHEMA-06`** A `z.record` with enum or literal-union keys is exhaustive; use `z.partialRecord()` when only some keys are expected.

Since: zod 4.0. Docs: https://zod.dev/api#records, https://zod.dev/api#zlooserecord

`z.record(keySchema, valueSchema)` takes two arguments in Zod 4. When the key schema is a
`z.enum` (or a union of literals), the record is exhaustive: the inferred type is
`Record<"en" | "pt", string>` and parsing fails if any key is missing. Keys outside the enum fail
with `unrecognized_keys`. Zod 3 made enum keys optional, so code ported from it can start
rejecting partial objects. Use `z.partialRecord()` when only some keys are expected.

### Bad

```ts
const localeSchema = z.enum(["en", "pt", "es"]);

// @ts-expect-error z.record needs a key schema and a value schema
const labelsSchema = z.record(z.string());

const translationsSchema = z.record(localeSchema, z.string());
const r = translationsSchema.safeParse({ en: "Save", pt: "Salvar" });
// fails: path ["es"], "Invalid input: expected string, received undefined"
```

The one-argument form does not compile, and a partial translation map is rejected at runtime.

### Good

```ts
const localeSchema = z.enum(["en", "pt", "es"]);

const labelsSchema = z.record(z.string(), z.string()); // any string key

const translationsSchema = z.partialRecord(localeSchema, z.string());
type Translations = z.infer<typeof translationsSchema>; // { en?: string; pt?: string; es?: string }

const r = translationsSchema.safeParse({ en: "Save", pt: "Salvar" }); // success
const bad = translationsSchema.safeParse({ en: "Save", fr: "Enregistrer" }); // fails: Unrecognized key: "fr"
```

`partialRecord` drops the exhaustiveness check but still limits keys to the enum.

### Notes

- Keep `z.record(localeSchema, ...)` when every key really is required, such as a price per currency
  that must be complete; the type then forces callers to fill all keys.
- `z.looseRecord(keySchema, valueSchema)` passes keys that do not match the key schema through
  instead of failing.
- The single-argument form `z.record(valueSchema)` is removed from the types in Zod 4; 4.6.7
  still accepts it at runtime. Pass the key schema; the migration is in ZOD-MIGRATE-06.

## ZOD-SCHEMA-07 Decode JSON text before validating it; z.json() does not parse strings

- **`ZOD-SCHEMA-07`** Decode JSON text with `JSON.parse` before validating it with a real schema; `z.json()` never parses a string.

Since: zod 4.1. Docs: https://zod.dev/codecs#jsonschema, https://zod.dev/codecs

`z.json()` checks that a value is JSON-compatible: strings, numbers, booleans, `null`, arrays and
plain objects of those. It does not call `JSON.parse`. Given the text `'{"a":1}'` it succeeds and
returns the same string, because a string is valid JSON data. Values like `Date`, `undefined` or
functions fail. To accept JSON text (a header, a `localStorage` value, a DB text column), decode
the string first, then validate the result with a real schema.

### Bad

```ts
const preferencesSchema = z.json();

declare const stored: string; // '{"theme":"dark","pageSize":20}'
const prefs = preferencesSchema.parse(stored);
// prefs is the string itself, not an object; no field was checked
```

The parse succeeds on any string, so the "validated" value is still unparsed text.

### Good

```ts
const jsonText = <T extends z.ZodType>(schema: T) =>
  z.codec(z.string(), schema, {
    decode: (text, ctx) => {
      try {
        return JSON.parse(text);
      } catch (err) {
        ctx.issues.push({ code: "invalid_format", format: "json", input: text, message: (err as Error).message });
        return z.NEVER;
      }
    },
    encode: (value) => JSON.stringify(value),
  });

const preferencesSchema = jsonText(z.object({ theme: z.enum(["light", "dark"]), pageSize: z.number().int() }));

declare const stored: string;
const result = preferencesSchema.safeParse(stored); // object on success; JSON or field issues on failure
const text = preferencesSchema.encode({ theme: "light", pageSize: 10 }); // back to a JSON string
```

The codec parses the text, reports bad JSON as an `invalid_format` issue, then validates the object.

### Notes

- This helper follows the pattern of the codecs docs page. The docs say such helpers
  are not built into Zod; copy one into your project.
- Codecs need zod 4.1 or later. Without them, use a transform and a pipe; this cannot be encoded back:

  ```ts
  const preferencesTextSchema = z
    .string()
    .transform((text, ctx) => {
      try { return JSON.parse(text) as unknown; } catch {
        ctx.addIssue({ code: "custom", message: "Invalid JSON" });
        return z.NEVER;
      }
    })
    .pipe(z.object({ theme: z.enum(["light", "dark"]), pageSize: z.number().int() }));
  ```

- Use `z.json()` itself for fields that hold arbitrary JSON you store as is (for example a
  webhook's `metadata`), or as the output schema of the codec when any JSON value is allowed.
- `.parse` and `.decode` behave the same at runtime; `.decode` types its input as `string`.
