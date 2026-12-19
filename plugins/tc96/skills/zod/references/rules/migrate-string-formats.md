---
id: ZOD-MIGRATE-01
title: Use top-level string format schemas
since: "4.0"
docs:
  - https://zod.dev/api#string-formats
---

# Use top-level string format schemas

Zod 4 moved string formats to their own functions: `z.email()`, `z.uuid()`, `z.url()`,
`z.ipv4()`, `z.iso.datetime()` and so on. The method forms on `z.string()` still run but are
marked `@deprecated`, and a few (such as `.ip()`) are gone. `z.uuid()` also got stricter, so
ids that passed in Zod 3 can now fail.

## Bad

```ts
const signupSchema = z.object({
  email: z.string().email(),           // deprecated
  accountId: z.string().uuid(),        // deprecated
  website: z.string().url(),           // deprecated
  createdAt: z.string().datetime(),    // deprecated
  // @ts-expect-error .ip() was removed in Zod 4
  lastLoginIp: z.string().ip(),
});
```

Deprecated methods keep working today but trigger editor warnings; `.ip()` no longer compiles.

## Good

```ts
const signupSchema = z.object({
  email: z.email(),
  accountId: z.uuid(),
  website: z.url(),
  createdAt: z.iso.datetime(),
  lastLoginIp: z.union([z.ipv4(), z.ipv6()]),
});
```

Each format is its own schema, so the intent is clear and the API is the one Zod keeps.

## Notes

- `z.uuid()` follows RFC 9562/4122: the variant bits must be `10`. Run on 4.6.7,
  `00000000-0000-0000-0000-000000000001` fails `z.uuid()` but passes `z.guid()` and Zod 3's
  `z.string().uuid()`. Use `z.guid()` for ids from systems that do not generate real UUIDs
  (test fixtures, legacy databases).
- `z.iso.datetime()` rejects offsets and local times by default; pass `{ offset: true }` or
  `{ local: true }` to allow them.
- The method forms are still correct in a file that imports `"zod/v3"`.
