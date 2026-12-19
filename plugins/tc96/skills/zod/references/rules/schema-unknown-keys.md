---
id: ZOD-SCHEMA-01
title: Choose how each object treats unknown keys
since: "4.0"
docs:
  - https://zod.dev/api#objects
---

# Choose how each object treats unknown keys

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

## Bad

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

## Good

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

## Notes

- Forwarding a webhook to another system: use `z.looseObject` so fields you did not model survive.

  ```ts
  const stripeLikeEventSchema = z.looseObject({ id: z.string(), type: z.string() });
  declare const payload: unknown;
  const event = stripeLikeEventSchema.parse(payload); // other keys stay on `event`
  ```

- `.strict()` and `.loose()` still work on 4.6.7 and are not deprecated; `.passthrough()` is.
  Prefer `z.strictObject()` / `z.looseObject()`. Which object methods are deprecated is decided
  in ZOD-MIGRATE-04 (migrate-object-api.md § Notes).
- Strictness applies to one level. Nested objects need their own `z.strictObject`.
