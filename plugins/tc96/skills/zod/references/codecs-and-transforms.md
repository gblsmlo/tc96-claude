---
description: The order preprocess, checks, refinements, transforms and pipes run in, where default and catch go, and ready codecs.
docs:
  - https://zod.dev/api
  - https://zod.dev/codecs
  - https://zod.dev/packages/mini
---

# Codecs and transforms

Scope: the order in which Zod runs preprocess, checks, refinements, transforms and pipes; where to place `.default` and `.catch`; `.overwrite` next to `.transform`; what `.encode()` runs; and ready-made two-way codecs.

## The value pipeline

For `z.preprocess(fn, inner).pipe(next)` Zod runs, in order:

| Order | What runs | Sees | If it fails |
| --- | --- | --- | --- |
| 1 | `z.preprocess(fn, ...)` | the raw input (`unknown`) | issues pushed in `fn` are reported |
| 2 | type check of the inner schema | preprocess output | stops: no checks, refinements or transforms run. A field that fails here (missing, wrong type, literal or enum mismatch) also skips an object-level `.refine` on its parent |
| 3 | checks and refinements, in the order written (`.min`, `.regex`, `.refine`, `.overwrite`, `.trim`) | the typed value | all of them run and all issues are reported, unless one has `abort: true` |
| 4 | `.transform(fn)` | the checked value | skipped if any earlier step reported an issue |
| 5 | `.pipe(next)` | the transform output | `next` runs its own rows 2 to 4 |

Confirmed by logging from each callback: `preprocess > refine > transform > pipe-refine`, and a transform after a failing refine is never called. The literal and enum case of row 2 was confirmed on 4.6.7: an `invalid_value` field skips the parent refine.

Checks run in the order you write them, mutations included:

```ts
z.string().trim().min(2).safeParse(" a ").success; // false: min sees "a"
z.string().min(2).trim().safeParse(" a ").success; // true:  min sees " a "
```

The rules that act on this order:

| Case | Rule |
| --- | --- |
| Pick refine, superRefine, overwrite, transform, pipe or preprocess | `rules/refine-choose-tool.md` |
| Parse text in stages (trim, format, convert, check) | `rules/pattern-pipe-stages.md` |
| Stop after one failing check | `rules/refine-abort.md` |
| Compare two fields, run the object refine early with `when` | `rules/refine-cross-field.md` |
| Fail from inside a refine or transform (`ctx` issue plus `z.NEVER`, never `throw`) | `rules/refine-no-throw.md` |

## Placing default and catch

What `.optional`, `.default`, `.prefault` and `.catch` accept and return: `rules/schema-optional-default.md`. Where to put them:

| Want | Write | Not |
| --- | --- | --- |
| field may be missing, fall back to a value | `z.number().default(20)` | `z.number().optional().default(20)` (works, adds nothing) |
| bad query-string values fall back | `z.coerce.number().int().min(1).catch(1)` on the field | `.catch` on the whole object (one bad field resets all) |
| log what was caught | `.catch((ctx) => ...)` and read `ctx.value`, `ctx.issues` | `ctx.input`, `ctx.error` (deprecated in 4.6.7) |

```ts
const listQuerySchema = z.object({
  page: z.coerce.number().int().min(1).catch(1),
  pageSize: z.coerce.number().int().min(1).max(100).catch(20),
  sort: z.enum(["newest", "oldest"]).default("newest"),
});

listQuerySchema.parse({ page: "abc", pageSize: "500" }); // { page: 1, pageSize: 20, sort: "newest" }
```

## overwrite and transform

When to choose `.overwrite(fn)`: `rules/refine-choose-tool.md`. How the two differ:

| | `.transform(fn)` | `.overwrite(fn)` |
| --- | --- | --- |
| May change the type | yes | no |
| Position in pipeline | after all checks | among the checks, in written order |
| Later `.min()` etc. available | no (it is a pipe) | yes, same schema type |
| Runs during `.encode()` | throws `Encountered unidirectional transform during encode` | yes |

`.trim()`, `.toLowerCase()`, `.toUpperCase()` and `.normalize()` behave like `.overwrite`.

## Codecs

When to use a codec instead of a transform, and a codec inside an object payload: `rules/pattern-codec.md`. `z.codec(inputSchema, outputSchema, { decode, encode })` is a pipe with a function in each direction:

| Direction | Call | Order |
| --- | --- | --- |
| forward | `.parse()`, `.decode()`, `z.decode(schema, v)` | input schema, then `decode`, then output schema |
| backward | `.encode()`, `z.encode(schema, v)` | output schema, then `encode`, then input schema |

What else runs during `.encode()` (confirmed by running). `.transform`, `.default`, `.prefault` and `.catch` are in `rules/pattern-codec.md § Notes`.

| Part | During encode |
| --- | --- |
| checks and `.refine` on either side | run; failure gives a `ZodError` |
| `.trim()`, `.overwrite()` | run |
| `z.preprocess()` | throws `$ZodEncodeError`, like `.transform()`; replace both with codecs in a schema you encode |
| async `decode` / `encode` | need `decodeAsync` / `encodeAsync`; the sync call throws |

`z.invertCodec(codec)` swaps the two sides. It does not reach codecs nested inside other schemas.

## Reusable codecs

Each codec below was run in both directions; the comments show the results. JSON text to a typed object is `rules/schema-json-text.md`. In a payload built from these, `z.input` is the wire type and `z.output` the app type: decode where data comes in, encode where it goes out.

### ISO datetime string and Date

```ts
export const isoDateTime = z.codec(z.iso.datetime({ offset: true }), z.date(), {
  decode: (text) => new Date(text),
  encode: (date) => date.toISOString(),
});

isoDateTime.decode("2025-06-01T10:00:00+02:00"); // Date 2025-06-01T08:00:00.000Z
isoDateTime.encode(new Date("2025-06-01T08:00:00Z")); // "2025-06-01T08:00:00.000Z"
isoDateTime.safeDecode("2025-06-01").success; // false: date only, no time
```

Encoding an invalid `Date` fails on the output schema (`invalid_type`), so `toISOString()` never throws.

### Comma list and string array

```ts
export const commaList = z.codec(
  z.string(),
  z.array(z.string().trim().min(1).regex(/^[^,]*$/, "no commas inside an item")),
  {
    decode: (text) => (text === "" ? [] : text.split(",")),
    encode: (items) => items.join(","),
  },
);

commaList.decode("red, green,blue"); // ["red", "green", "blue"]
commaList.decode("");                // []
commaList.safeDecode("a,,b").success; // false: too_small at [1]
commaList.encode(["red", "green"]);  // "red,green"
```

The item rules run in both directions, so `encode(["a", ""])` and `encode(["a,b"])` fail instead of producing text that decodes to something else.

### Decimal string and integer cents

```ts
export const decimalCents = z.codec(z.string().regex(/^-?\d+\.\d{2}$/), z.int(), {
  decode: (text) => {
    const negative = text.startsWith("-");
    const [whole, fraction] = text.replace("-", "").split(".");
    const cents = Number(whole) * 100 + Number(fraction);
    return negative ? -cents : cents;
  },
  encode: (cents) => {
    const sign = cents < 0 ? "-" : "";
    const abs = Math.abs(cents);
    return `${sign}${Math.trunc(abs / 100)}.${String(abs % 100).padStart(2, "0")}`;
  },
});

decimalCents.decode("19.99"); // 1999
decimalCents.decode("-3.50"); // -350
decimalCents.encode(7);       // "0.07"
decimalCents.safeEncode(12.5).success; // false: output schema requires an int
```

It splits the string instead of computing `Number(text) * 100`: `19.99 * 100` is `1998.9999999999998` in JavaScript.
