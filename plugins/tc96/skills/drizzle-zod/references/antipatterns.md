---
description: Zod boundary antipatterns of drizzle-zod, each with its DRZ-* ID, the fix and where the rule body lives.
---

# Zod boundary antipatterns


Rows without a `DRZ-*` ID cite the section, never an invented ID. The Body column is a rule file of `drizzle` or a section of a note listed in this skill's `docs:` ("Reads", "Writes", "Hub", "Zod").

| Antipattern | ID | Fix | Body |
| --- | --- | --- | --- |
| A hand-written `z.object` repeating a table's columns | `DRZ-ZOD-01` | `create*Schema(table)`, then narrow | Drizzle-Zod note § 0.2 |
| `.extend({ name: z.string().min(2) })` over a generated column | `DRZ-ZOD-02` | `createInsertSchema(t, { name: (s) => s.min(2) })` | Drizzle-Zod note § 4 |
| `createInsertSchema(users)` as the request body | `DRZ-ZOD-03` | `.pick()` the caller's fields, `.strict()` | Drizzle-Zod note § 2 |
| `authorId`/`ownerId`/`tenantId`/`role` read from the body | `DRZ-ZOD-03` | add it from the session after parsing | Drizzle-Zod note § 5 |
| `createSelectSchema(users)` returned with the password hash | `DRZ-ZOD-03` | `.omit({ passwordHash: true })` | Drizzle-Zod note § 2 |
| `new Date(body.publishedAt)` around `parse` | `DRZ-ZOD-04` | `createSchemaFactory({ coerce: { date: true } })` | Drizzle-Zod note § 3 |
| `Number(req.query.limit)` before `parse` | `DRZ-ZOD-04` | `coerce: { number: true }`; a plain schema follows [schema-coercion-pitfalls.md](../../zod/references/rules/schema-coercion-pitfalls.md) | Drizzle-Zod note § 3 |
| `bio: z.string().max(280)` on a nullable column | `DRZ-ZOD-05` | `bio: (s) => s.max(280)`, or `.nullish()` | Drizzle-Zod note § 4.1 |
| An update schema that lets `{}` reach `set()` | `DRZ-ZOD-06` | `.refine((v) => Object.keys(v).length > 0)` | Drizzle-Zod note § 6 |
| A `jsonb().$type<T>()` written straight from the body | `DRZ-ZOD-07` | a Zod schema for `T` in the refinement | Drizzle-Zod note § 4.3 |
| `import { z } from 'zod'` on zod 3.25, next to drizzle-zod | no ID | the import line of [project.md § 1](../../zod/references/project.md) | Drizzle-Zod note § 1.2 |
| An email column trusted as validated | no ID | `(s) => s.pipe(z.email())`; string formats in [api-schemas.md](../../zod/references/api-schemas.md) | Drizzle-Zod note § 1 |
| A typo in a refinement key, never type-checked | no ID | run `tsc --noEmit` | Drizzle-Zod note § 4.2 |
| `coerce: true` on a query string's booleans | no ID | coerce only what the transport cannot carry | Drizzle-Zod note § 3 |
| Several positional inputs after `db` (`posts(db, authorId, userId, page)`) | `DRZ-CORE-03` | `db: Database`, then one typed input object | [core-function-shape.md](../../drizzle/references/rules/core-function-shape.md) |
