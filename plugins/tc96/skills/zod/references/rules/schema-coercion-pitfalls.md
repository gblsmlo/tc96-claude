---
id: ZOD-SCHEMA-03
title: Avoid z.coerce surprises with strings from env and query params
since: "4.0"
docs:
  - https://zod.dev/api#coercion
  - https://zod.dev/api#stringbool
  - https://zod.dev/v4/changelog#zcoerce-updates
---

# Avoid z.coerce surprises with strings from env and query params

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

## Bad

```ts
const envSchema = z.object({
  FEATURE_BETA: z.coerce.boolean(),
  MAX_RETRIES: z.coerce.number(),
});

const env = envSchema.parse({ FEATURE_BETA: "false", MAX_RETRIES: "" });
// { FEATURE_BETA: true, MAX_RETRIES: 0 }
```

The flag is switched on by `"false"`, and an empty value silently becomes zero retries.

## Good

```ts
const envSchema = z.object({
  FEATURE_BETA: z.stringbool().default(false),
  MAX_RETRIES: z.string().trim().min(1).pipe(z.coerce.number<string>().int().nonnegative()),
});

const env = envSchema.parse({ FEATURE_BETA: "false", MAX_RETRIES: "3" });
// { FEATURE_BETA: false, MAX_RETRIES: 3 }; MAX_RETRIES: "" now fails with too_small
```

`z.stringbool()` maps known words and rejects the rest; checking the string before coercing stops `""` from turning into `0`.

## Notes

- `z.stringbool()` accepts `true 1 yes on y enabled` and `false 0 no off n disabled`,
  case-insensitive by default; both lists are configurable.
- Its input type is `string`. The input type of every `z.coerce.*` schema is `unknown`.
- For dates from text prefer a format check over `z.coerce.date()` so `null` is not read as 1970:
  `z.iso.date()` or `z.iso.datetime()`, then `.transform((s) => new Date(s))` if you need a `Date`.
- `z.coerce.number()` still rejects `NaN`, so `"abc"` fails; only empty and whitespace strings slip through.
- Piping a string schema into a coerce schema needs the input generic, `z.coerce.number<string>()`,
  because the default input type `unknown` does not fit the pipe's `string`.
