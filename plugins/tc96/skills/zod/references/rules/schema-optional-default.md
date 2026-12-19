---
id: ZOD-SCHEMA-05
title: Pick optional, nullable, default, prefault or catch on purpose
since: "4.0"
docs:
  - https://zod.dev/api#defaults
  - https://zod.dev/api#optionals
---

# Pick optional, nullable, default, prefault or catch on purpose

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

## Bad

```ts
const settingsSchema = z.object({
  // the default is an input-shaped string, but .default() wants the output (string[])
  // @ts-expect-error default must match the output type
  tags: z.string().transform((s) => s.split(",")).default("general"),
  pageSize: z.number().int().catch(20), // hides a client sending "abc"
});
```

The `.default` does not compile, and `.catch` turns a client bug into a silent fallback.

## Good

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

## Notes

- What `.default()` did in Zod 3 and how code written for it changes: ZOD-MIGRATE-06
  (migrate-silent-changes.md).
- `.default()` reacts only to `undefined`. To default a `null` too, use `.nullish()` and map it in a `.transform`.
- `.catch()` fits values where a fallback is truly fine (a stale cached preference), not request bodies.
- `.exactOptional()` makes a key omissible but rejects an explicit `undefined`.
