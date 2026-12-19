---
id: ZOD-ERROR-05
title: Localize messages with z.config and a built-in locale
since: "4.0"
docs:
  - https://zod.dev/error-customization#internationalization
---

# Localize messages with z.config and a built-in locale

Zod 4 ships translated error maps for many languages. You select one with
`z.config(z.locales.<name>())`, which sets the lowest-priority (locale) error map for the whole
process. Rewriting every default message by hand with `error` params duplicates work, misses
issue types you did not think of, and drifts from Zod's own wording.

## Bad

```ts
const invoiceSchema = z.object({
  number: z.string({ error: "Campo obrigatório" }).min(5, "Muito curto"),
  total: z.number({ error: "Deve ser um número" }).positive("Deve ser positivo"),
  dueDate: z.iso.date(), // forgot this one: message stays in English
});
```

Each field needs its own Portuguese text, and anything not covered (`dueDate` here) still answers
"Invalid ISO date".

## Good

```ts
z.config(z.locales.ptBR());

const invoiceSchema = z.object({
  number: z.string().min(5),
  total: z.number().positive(),
  dueDate: z.iso.date(),
});
// z.number().safeParse("x") -> "Entrada inválida: esperava um número, recebeu um texto"
```

Every default message, for every issue code, now comes from the `pt-BR` map. Schema- or
check-level `error` params still win where you need product-specific text.

## Portuguese locales in 4.6.7

| Export | File | Variant |
| --- | --- | --- |
| `z.locales.ptBR` | `zod/v4/locales/pt-BR` | Brazilian Portuguese ("arquivo", "registro") |
| `z.locales.pt` | `zod/v4/locales/pt` | European Portuguese ("ficheiro", "registo") |

## zod/mini

`zod/mini` loads no locale, so every issue's message is just "Invalid input" until you call
`z.config` yourself:

```ts
import * as z from "zod/mini";
import { ptBR } from "zod/locales";

z.config(ptBR());
z.number().safeParse("x"); // "Entrada inválida: esperava um número, recebeu um texto"
```

Confirmed on 4.6.7: before `z.config`, `z.number().safeParse("x")` from `zod/mini` reports
`"message": "Invalid input"`.

## Notes

- The regular `zod` package registers `en` automatically; an explicit `z.config(z.locales.xx())`
  replaces it regardless of import order.
- `z.config` is global. Call it once at startup; do not switch locale per request on a shared
  server. For per-request language, keep Zod's messages as-is and translate on render by
  `issue.code` (ZOD-ERROR-04 (error-branch-on-code.md)), or pass a per-parse `error` function.
- To load a locale on demand: `const { default: ptBR } = await import("zod/v4/locales/pt-BR.js");`
  then `z.config(ptBR())`.
