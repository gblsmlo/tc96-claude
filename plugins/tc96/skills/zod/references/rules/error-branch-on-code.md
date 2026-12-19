---
id: ZOD-ERROR-04
title: Branch and assert on issue code and path, not message text
since: "4.0"
docs:
  - https://zod.dev/error-customization#internationalization
  - https://zod.dev/v4/changelog
---

# Branch and assert on issue code and path, not message text

Messages are for people: they change when you add a custom `error`, load a locale, or upgrade Zod.
The `code` and `path` of each issue are the stable contract. Code that matches on message strings
breaks silently the day someone translates the app, and tests that compare messages fail on every
wording change.

## Bad

```ts
const webhookSchema = z.object({ url: z.url(), secret: z.string().min(32) });

declare const payload: unknown;
const r = webhookSchema.safeParse(payload);
if (!r.success) {
  const badUrl = r.error.issues.some((i) => i.message === "Invalid URL");
  const shortSecret = r.error.issues.some((i) => i.message.includes("characters"));
}
```

After `z.config(z.locales.ptBR())`, the URL issue reads "Formato do URL inválido" and the length
issue reads "Pequeno demais: …" (confirmed on 4.6.7), so both flags turn `false` without any error.

## Good

```ts
const webhookSchema = z.object({ url: z.url(), secret: z.string().min(32) });

declare const payload: unknown;
const r = webhookSchema.safeParse(payload);
if (!r.success) {
  const badUrl = r.error.issues.some((i) => i.code === "invalid_format" && i.path[0] === "url");
  const shortSecret = r.error.issues.some(
    (i) => i.code === "too_small" && i.path[0] === "secret" && i.minimum === 32,
  );
}
```

`i.code` is a string-literal union, so TypeScript narrows `i` and `i.minimum` type-checks after the
`too_small` test.

## Issue codes

Each code, what triggers it and its extra fields: `../errors.md § Issue codes: what triggers them`.

## Notes

- Zod 3 codes that are gone: `invalid_enum_value` and `invalid_literal` became `invalid_value`;
  `invalid_date` became `invalid_type`; `invalid_string` became `invalid_format`.
- `z.ZodIssueCode` is the Zod 3 enum; Zod 4 keeps it marked `@deprecated` (4.6.7
  `compat.d.ts`). Write the string: `z.ZodIssueCode.custom` → `"custom"`, as in
  `ctx.addIssue({ code: "custom", message: "…" })`.
- To tag your own refinements, pass `params` and branch on `iss.params`:
  `.refine(fn, { error: "…", params: { reason: "coupon_expired" } })`.
- In tests, assert on `{ code, path }`, e.g.
  `expect(err.issues).toContainEqual(expect.objectContaining({ code: "too_small", path: ["qty"] }))`.
