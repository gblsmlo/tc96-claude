---
id: ZOD-PARSE-02
title: Parse async schemas with parseAsync or safeParseAsync
since: "4.0"
docs:
  - https://zod.dev/basics#parsing-data
  - https://zod.dev/codecs#async-and-safe-variants
---

# Parse async schemas with parseAsync or safeParseAsync

A schema becomes async as soon as any refinement or transform anywhere inside it returns a
Promise. Zod cannot run that from a synchronous method. In 4.6.7 both `.parse()` and
`.safeParse()` throw `$ZodAsyncError` with the message
`Encountered Promise during synchronous parse. Use .parseAsync() instead.`
Note that `.safeParse()` throws here too, so the usual "safeParse never throws" assumption breaks.

## Bad

```ts
declare function emailTaken(email: string): Promise<boolean>;

const signUpSchema = z.object({
  email: z.email().refine(async (e) => !(await emailTaken(e)), "Email already registered"),
  password: z.string().min(12),
});

declare const body: unknown;
const result = signUpSchema.safeParse(body); // throws $ZodAsyncError, does not return a result
```

Every call throws `Encountered Promise during synchronous parse`, whatever the input.

## Good

```ts
declare function emailTaken(email: string): Promise<boolean>;

const signUpSchema = z.object({
  email: z.email().refine(async (e) => !(await emailTaken(e)), "Email already registered"),
  password: z.string().min(12),
});

export async function validateSignUp(body: unknown) {
  const result = await signUpSchema.safeParseAsync(body);
  if (!result.success) return { ok: false as const, issues: result.error.issues };
  return { ok: true as const, user: result.data };
}
```

`safeParseAsync` awaits every async check and returns the same result shape as `safeParse`.

## Notes

- The same applies to async `.transform()`, `.superRefine()` and `.check()` callbacks, and to
  any schema that nests one (an async field makes the whole object async).
- TypeScript does not flag this; the schema type does not record "async". Name such schemas
  clearly or keep the async check out of the schema (run it after a sync parse).
- Codecs have `decodeAsync` / `safeDecodeAsync` for the same reason.
