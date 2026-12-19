---
id: ZOD-PERF-03
title: Use zod/mini only under a strict client bundle budget
since: "4.0"
docs:
  - https://zod.dev/packages/mini
---

# Use zod/mini only under a strict client bundle budget

`zod/mini` has the same features as `zod` with a functional, tree-shakable API: wrappers are
functions (`z.optional(x)`) and checks go through `.check(z.minLength(1))`. It is smaller in a
browser bundle, but it is more verbose and loads no locale, so every message is
"Invalid input" until you call `z.config(en())`. The docs recommend regular Zod unless bundle
size is an unusually strict constraint; on the server it buys nothing.

## Bad

```ts
import * as z from "zod/mini";

// Server-side env parsing: bundle size does not matter here.
const envSchema = z.object({
  DATABASE_URL: z.url(),
  PORT: z.optional(z.coerce.number().check(z.int(), z.gte(1), z.lte(65535))),
});
// A bad PORT produces the issue message "Invalid input" (no locale loaded).
```

Harder to read, and errors lose their English messages, for no size benefit.

## Good

```ts
// Server: regular Zod
const envSchema = z.object({
  DATABASE_URL: z.url(),
  PORT: z.coerce.number().int().min(1).max(65535).optional(),
});
```

```ts
// Size-critical browser widget: the same rules in Zod Mini, with English messages loaded
import * as z from "zod/mini";
import { en } from "zod/locales";
z.config(en());

const newsletterFormSchema = z.object({
  email: z.email(),
  name: z.optional(z.string().check(z.minLength(1), z.maxLength(80))),
});
```

Use the chain API by default; switch a client entry point to Mini only when you measured a need.

## Notes

- Docs figures (gzip): an object of string, number and boolean is about 4.0 kB with Mini
  versus 13.1 kB with Zod. Measure your own bundle before switching.
- Confirmed on 4.6.7: without a locale, Mini issues read "Invalid input"; after `z.config(en())`
  they read e.g. "Invalid email address".
