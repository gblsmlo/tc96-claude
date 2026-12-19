---
description: Primitives, string formats, numbers and special-purpose schemas of zod 4, with the version each arrived in.
docs:
  - https://zod.dev/api
  - https://zod.dev/basics
---

# API: schemas

Scope: the schema factories of `zod` 4.6.7 that app code uses: primitives, string formats,
numbers and special-purpose schemas. "Since" is the first 4.x minor whose published types contain
the API (checked against 4.0.0 ... 4.6.0 on npm); no version means 4.0. Objects, collections,
unions, modifiers, parse methods and import paths: `api-objects.md`.

## Primitives

| API | What it does | Note / since |
| --- | --- | --- |
| `z.string()` `z.number()` `z.boolean()` `z.bigint()` `z.date()` `z.symbol()` | Match that JS type | `z.number()` rejects `NaN` and `Infinity`. |
| `z.undefined()` `z.null()` `z.void()` | Match `undefined` / `null` / `undefined` | |
| `z.any()` `z.unknown()` `z.never()` | Accept anything / accept anything typed as `unknown` / accept nothing | Prefer `unknown` over `any`. |
| `z.nan()` | Matches `NaN` only | |
| `z.coerce.string()` `.number()` `.boolean()` `.bigint()` `.date()` | Run `String(x)`, `Number(x)` and so on before validating | What each one returns for `""`, `null` and `"false"`: `rules/schema-coercion-pitfalls.md`. |
| `z.instanceof(Class)` | `x instanceof Class` | |
| `z.custom<T>(fn?)` | Your own predicate, typed as `T` | Cannot become JSON Schema. |

## String formats (top-level functions)

Each returns a string schema, so `.min()`, `.max()` and the other string checks still apply. Why
to use these over the chained `z.string().email()` forms: `rules/migrate-string-formats.md`.

| API | Accepts | Note / since |
| --- | --- | --- |
| `z.email()` | Email address | Takes `{ pattern }` to swap the regex. |
| `z.uuid()` | RFC 9562 UUID (variant checked) | `z.uuidv4()`, `z.uuidv6()`, `z.uuidv7()` pin a version. |
| `z.guid()` | Any 8-4-4-4-12 hex id | Looser than `z.uuid()`. |
| `z.url()` | Anything `new URL()` parses, any protocol | `ftp://` passes. |
| `z.httpUrl()` | `http` or `https` URL only | 4.1 |
| `z.hostname()` | Host name | 4.1 |
| `z.emoji()` | One emoji | |
| `z.base64()` `z.base64url()` `z.hex()` | Encoded data | `z.hex()` 4.1 |
| `z.hash("sha256", { enc })` | Hash digest | Algorithms: md5, sha1, sha256, sha384, sha512. Encodings: hex (default), base64, base64url. 4.1 |
| `z.jwt({ alg })` | Three-part JWT | Does not verify the signature. |
| `z.nanoid()` `z.cuid2()` `z.ulid()` `z.xid()` `z.ksuid()` | Id formats | `z.cuid()` exists but is deprecated (CUID v1 leaks timestamps). |
| `z.ipv4()` `z.ipv6()` | IP address | |
| `z.cidrv4()` `z.cidrv6()` | CIDR block, e.g. `10.0.0.0/8` | |
| `z.mac()` | MAC address | 4.2 |
| `z.e164()` | Phone number in E.164 form, e.g. `+5511999999999` | |
| `z.creditCard()` | Card number | 4.5 |
| `z.iban()` | IBAN | 4.6 |
| `z.currencyCode()` | ISO 4217 code, upper case (`BRL` passes, `brl` fails) | Added in a 4.6 patch; not in 4.6.0. |
| `z.iso.date()` | `YYYY-MM-DD` | |
| `z.iso.time()` | `HH:MM[:SS[.s]]` | Takes `{ precision }`. |
| `z.iso.datetime()` | ISO 8601 with `Z` | What `{ offset: true }` and `{ local: true }` allow: `rules/migrate-string-formats.md`. |
| `z.iso.duration()` | ISO 8601 duration, e.g. `P3D` | |
| `z.stringFormat(name, fnOrRegex)` | Your own named format | Issues report `format: name`. |
| `z.templateLiteral(["inv_", z.number()])` | Strings shaped like a TS template literal type | Infers `` `inv_${number}` ``. |

String checks and transforms on `z.string()`: `min`, `max`, `length`, `nonempty`, `regex`,
`includes`, `startsWith`, `endsWith`, `lowercase`, `uppercase`, `trim`, `normalize`,
`toLowerCase`, `toUpperCase`, `slugify` (4.2).

## Numbers

| API | Accepts | Note / since |
| --- | --- | --- |
| `z.number()` | Finite number | `.min` `.max` `.gt` `.lt` `.positive` `.nonnegative` `.negative` `.nonpositive` `.multipleOf`. |
| `z.int()` | Safe integer | Prefer over `z.number().int()`. |
| `z.int32()` `z.uint32()` | Integer in the 32-bit signed / unsigned range | |
| `z.float32()` `z.float64()` | Number in the float32 / float64 range | |
| `z.int64()` `z.uint64()` | `bigint` in the 64-bit range | Output is `bigint`. |

```ts
const orderLineSchema = z.object({
  sku: z.string().min(1),
  quantity: z.int().positive(),
  unitPriceCents: z.int().nonnegative(),
  discountPct: z.number().min(0).max(100).multipleOf(0.5),
});
type OrderLine = z.infer<typeof orderLineSchema>;
```

## Special-purpose schemas

| API | What it does | Note / since |
| --- | --- | --- |
| `z.stringbool()` | Codec from string to boolean | Takes `{ truthy, falsy, case }`. Accepted words and what fails: `rules/schema-coercion-pitfalls.md`. |
| `z.file()` | A `File` object; `.min()` `.max()` bytes, `.mime()` | |
| `z.json()` | Any JSON-compatible value | Why it does not parse JSON text: `rules/schema-json-text.md`. |
| `z.xor([A, B])` | Exactly one option must match | Two matches give `invalid_union` with "more than one option matched". 4.2 |
| `z.codec(In, Out, { decode, encode })` | Two-way transform | 4.1. When to use one: `rules/pattern-codec.md`. |
| `z.invertCodec(codec)` | Swap a codec's direction | 4.4 |
| `z.lazy(() => S)` | Defer a schema (recursion) | How to write recursive objects: `rules/schema-recursive-getters.md`. |
| `z.promise(S)` `z.function()` | Promise / function schemas | How to define a validated function: `rules/migrate-function.md`. |

```ts
const envSchema = z.object({
  DATABASE_URL: z.url(),
  PORT: z.coerce.number().pipe(z.int().min(1).max(65535)),
  ENABLE_BILLING: z.stringbool().default(false),
});
declare const rawEnv: Record<string, string | undefined>;
const env = envSchema.parse(rawEnv);
```
