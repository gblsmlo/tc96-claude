---
name: drizzle-zod
description: 'Writes, fixes, tests or reviews the Zod schemas generated from Drizzle tables with drizzle-zod (createSelectSchema, createInsertSchema, createUpdateSchema, createSchemaFactory), against the DRZ-ZOD-* rules and the SCH-* rules. Use whenever a request body, a response, a PATCH or a query string is built from a table, even if drizzle-zod is not named: a body that takes status or tenantId from the caller, a response that returns a password hash, a nullable column that stopped accepting null, a jsonb column that accepts any JSON, PATCH with {} reaching set(), a "true" or "5" string not coerced, a contract that drifted from its table. Not for hand-written schemas or a contract that cannot import the table (zod), tables and migrations (drizzle-schema) or queries (drizzle-query).'
version: 1.0.1
defines: [DRZ-ZOD]
rules:
  - SCH@^1
  - ZOD-SCHEMA@^2
  - ZOD-PARSE@^2
  - ZOD-ERROR@^2
  - DRZ-CORE@^2
  - TEST@^1
---

# drizzle-zod

Narrow the schemas drizzle-zod generates from a table into what a caller may send and see, in one of two modes. The rules are below, the code that applies them is in [examples](references/examples.md); the API comes from [orm.drizzle.team/docs/zod](https://orm.drizzle.team/docs/zod).

| Asked to | Mode | Changes files |
| --- | --- | --- |
| write, fix, test a schema built from a table | write | yes |
| review, audit, check | review | no |

## Stops and hand-overs

| Case | Do |
| --- | --- |
| The project is on 1.x (`drizzle-orm/zod`, no `drizzle-zod` package) | Write the 1.x import; the rules and the structure hold ([Drizzle](../../docs/stack/typescript/drizzle.md) § 3, `DRZ-CORE-01`). |
| A contract in `packages/core` that cannot import the table (`SCH-05`) | Hand-written with `zod`, plus the drift test of `SCH-09` ([examples](references/examples.md) § 7). |
| A hand-written schema, parsing or its tests | `zod`; `ZOD-PARSE-01`, `ZOD-SCHEMA-01` and `ZOD-ERROR-04` still apply to a generated one. |
| A table, a column or a migration to change | `drizzle-schema`. |
| `drizzle-zod` or `zod` missing, or another version | Ask before installing. |
| A schema in use would reject what it accepted | Ask first: list its consumers (`SCH-10`). |
| No file in scope uses `createSelectSchema`, `createInsertSchema` or `createUpdateSchema` | Say so; stop. |

## Steps

1. **Line and rules.** `grep -m1 '"version"' node_modules/{drizzle-zod,drizzle-orm,zod}/package.json`; none: the lockfile (`DRZ-CORE-01`). A project file with `defines:` for `DRZ-ZOD` (`grep -rlE "^defines:.*DRZ-ZOD" docs`) wins; say so under `Open`.
2. **Scope.** write: the table, the schemas derived from it and their callers. review: the files named, else the diff (`git diff --name-only <base>...HEAD`), else the package; keep what imports `drizzle-zod`. review keeps `git status --short` for step 5.
3. **Apply the rules below.** write: open the section of [examples](references/examples.md) for the schema (table schemas, body, response, PATCH, query, jsonb, drift) and follow its shape; a departure the rules or the project require goes under `Open`. review compares against the same section and scans for candidates; a hit is confirmed only by its rule line and reason:
   `grep -nE "create(Select|Insert|Update)Schema\(|createSchemaFactory|coerce|\.parse\(" <files>`
4. **Tests.** Each rule a schema states has an accepted case, checked on the parsed output, and a refused case asserted on `code` and `path` (`SCH-11`, `ZOD-ERROR-04`). Add a refused case for a server-owned column (`SCH-06`) and an absent secret (`SCH-07`). write adds the missing ones; review reports them.
5. **Prove it.**

   | Mode | Check | Passes when |
   | --- | --- | --- |
   | write | the changed test files and the tests of what was changed, one by one (`bun test ./<path>.test.ts`, or the project's runner), then `scripts.typecheck`, else `bun check` (`TEST-08`) | exit 0 |
   | review | every finding has `file:line`, the quoted line, an ID | none without them |
   | review | `git status --short` now and at step 2 | the same |

   Cannot run: `Not run`.

## Rules

Each rule: the kind (a project **decision**, or a **trap** that fails silently or only with real data), the rule, and why.

- **`DRZ-ZOD-01`** decision. `SCH-04` with drizzle-zod: take the schema of a table row from `createInsertSchema`, `createSelectSchema` or `createUpdateSchema`, never from a hand-written Zod schema, wherever the table can be imported. A contract entry that cannot import the table (`SCH-05`) is the exception, with the drift test of `SCH-09`.
- **`DRZ-ZOD-03`** decision. `SCH-06` and `SCH-07` with drizzle-zod: narrow a request schema to the fields the caller may set (`.pick()`, or `.omit()` of server-owned columns), and `.omit()` from a response schema the columns the caller must not see; never the table's whole schema at the boundary.
- **`DRZ-ZOD-04`** decision. `SCH-08` with drizzle-zod: coerce a value the transport carries as a string through `createSchemaFactory({ coerce })`, never by hand before or after parsing.
- **`DRZ-ZOD-05`** trap. A refinement that replaces a nullable or optional column with a plain Zod schema restates `.nullable()`, `.optional()` or `.nullish()`; prefer the callback form, which keeps them. Why: a replacement drops them without an error.
- **`DRZ-ZOD-06`** trap. Reject the empty object in a PATCH body derived from `createUpdateSchema` before it reaches `set()`. Why: `{}` parses, and `set({})` throws.
- **`DRZ-ZOD-07`** trap. Give a `json` or `jsonb` column typed with `$type<T>()` a Zod schema for `T` through the refinement argument wherever it is written. Why: the generated schema accepts any JSON.

Unknown keys of a body are refused (`SCH-06`, `ZOD-SCHEMA-01`) with `z.strictObject(Schema.pick({ ... }).shape)`: a generated object strips them. Parse with `safeParse` (`ZOD-PARSE-01`).

## Report

```text
drizzle-zod <write|review>: <scope>: <n> files; <drizzle-zod version, or drizzle-orm/zod on 1.x> (drizzle-orm <version>, zod <version>)
Changed: <file:line> — <what> (<ID>)                     # write
Findings: <file:line> — <ID> — `<line>` — <what breaks>  # review, SCH-* by severity first
Pass: <file>                                             # review
Checks: <check> → <result>; Not run: <check, why>
Open: <questions; project rules that differ; proofs owed (SCH-09)>
```
