---
name: drizzle-zod
description: Generates Zod schemas from Drizzle tables (createInsertSchema, createUpdateSchema, createSelectSchema) for bodies, PATCH and responses, guarding mass assignment and secret leaks. Not for plain Zod (zod), queries or reviews.
docs:
  - /drizzle-team/drizzle-orm-docs
  - ../../docs/drizzle/drizzle-zod.md
  - ../../docs/drizzle/drizzle-writes-and-transactions.md
  - ../../docs/drizzle/drizzle-orm.md
tags:
  - skill
  - drizzle
  - zod
  - validation
# Before finishing, run bunx tsc --noEmit and bun test; the result goes into the Delivery block.
rules:
  - DRZ-ZOD
  - SCH@^1
hooks:
  Stop:
    - hooks:
        - type: command
          command: 'bash -c ''for d in "$CLAUDE_PROJECT_DIR/.claude/hooks" "${CLAUDE_PLUGIN_ROOT:-/nonexistent}/hooks"; do [ -x "$d/bun-verify.sh" ] && exec "$d/bun-verify.sh"; done; exit 0'''
          timeout: 900
---

# drizzle-zod

Generate the Zod schemas of a Drizzle table for a body, a PATCH or a response, then narrow, coerce and refine them: a generated schema describes what a row can hold, not what a caller may send or what travels over HTTP (`DRZ-ZOD-01`: a hand-written duplicate is a defect wherever the table can be imported; a contract entry the browser loads is the exception, Schema First § 4, `SCH-09`, written by `schema-write`). This skill owns `DRZ-ZOD-01` to `07`, whose bodies are the "Hub" § 6 and "Drizzle-Zod" §§ 0-8 notes of `docs:`. Every rule about Zod itself (imports, coercion, refinements, errors, inference) is `zod`'s; this skill points to it.

## References

Read the section a step names, whole, when the step is reached.

| File | Holds | Read at |
| --- | --- | --- |
| [project.md](../drizzle/references/project.md) | which Drizzle line, the project's checks, the report | step 1 (§ 1), step 4 (§ 2), § Report (§ 3) |
| [project.md](../zod/references/project.md) | which Zod a file uses, and the import line of a new file | step 1 (§ 1) |
| [v1.md](../drizzle/references/v1.md) | `drizzle-orm/zod` and the other 1.x changes | step 1, on `line 1.x`; § What changes |
| [schema.md](../drizzle/references/schema.md) | the column types and modifiers the generator reads, `$type<T>()` | step 2 |
| [api-objects.md](../zod/references/api-objects.md) | `.pick()`, `.omit()`, `.extend()`, `.partial()`, `.strict()`, parse methods | step 3 |
| [schema-coercion-pitfalls.md](../zod/references/rules/schema-coercion-pitfalls.md) | what `z.coerce` does to a string, a boolean, a date | step 2, for a coerced value |
| [schema-optional-default.md](../zod/references/rules/schema-optional-default.md) | optional, nullable and default: what each accepts | step 3, for a replacement refinement |
| [refine-choose-tool.md](../zod/references/rules/refine-choose-tool.md) | `refine`, `transform`, `pipe`, `overwrite`: which one | step 3, for a check beyond the generator |
| [parse-infer-types.md](../zod/references/rules/parse-infer-types.md) | `z.infer`, `z.input`, `z.output` | step 3, for the type of a body |
| [errors.md](../zod/references/errors.md) | `ZodError`, mapping to a 4xx body | step 3, at the route boundary |
| [json-schema.md](../zod/references/json-schema.md) | `z.toJSONSchema` for an OpenAPI document | step 3, when the schema is published |
| [recipes.md](references/recipes.md) | seven schemas for one feature, each executed, and the handler that wires them | step 3 |
| [antipatterns.md](references/antipatterns.md) | the grid with IDs and the file that holds each rule | steps 3 and 4 |
| [id-map.md](references/id-map.md) | where the body of each `DRZ-*` ID this skill cites lives | any finding |
| `scripts/self-check.sh` | versions (drizzle-zod, zod 3 and 4) and the zod-group AST scan | step 4 |
| project `docs/foundations/` and `docs/stack/` | the rules in force for the prefixes in `rules:`; the plugin note is the fallback | before the first step |

Context7 (the library id in `docs:`, topic `zod`) only for a generator option that neither these files nor the `drizzle` references cover; the Zod API is read from the `zod` references, never from Context7.

## When this skill stops or hands over

| Case | Do |
| --- | --- |
| A question only ("does `createUpdateSchema` accept `{}`?") | Answer from the rule with its ID. Write nothing. |
| The insert or update that consumes the parsed body | `drizzle-mutation`. |
| The read that produces the response | `drizzle-query`. |
| A shape that is not a table (webhook, login form, filter DTO, env vars) | `zod`. |
| A contract shared with the browser (`<c>.contract.ts`), even when its fields mirror a table | `schema-write`. |
| A Zod rule (import path, coercion, refinement, error format) | `zod`; follow its pointer in the table above. |
| The route's validator and error response | `elysia-schema`, `http-contract`. |
| A verdict on existing code | `drizzle-review`. |
| Drizzle or Zod not installed, or another version needed | Stop and ask as `project.md` § 4 says. |
| The project's doc for a prefix in `rules:` has another major version, or lists the rule in `local-changes` | Follow the project and report the difference. |

## Steps

1. **Which generator, which Zod.** Run `project.md` § 1 on the files the task touches: it prints the `drizzle-orm` line and the `drizzle-zod` version. On 0.x the generators come from `drizzle-zod`; on 1.x from `drizzle-orm/zod` (`v1.md` § What changes). Then run the Zod check of `project.md` § 1: it says which API each file is on and which import line a new file uses, including a Zod 3.25 project. A file that refines or extends a generated schema imports `z` from the same entry as the generator's own Zod.

2. **Four questions per schema**, in order:

   | Question | Then |
   | --- | --- |
   | Which direction? | Entering: `createInsertSchema` (create) or `createUpdateSchema` (change). Leaving: `createSelectSchema`. Not a table at all: plain Zod through `zod`; reuse a column's rule with `.shape.<column>` when it must match exactly. Tree § 0.1-0.2. |
   | What may this caller set, or see? | Narrow with `.pick()` (an allow-list, best for bodies) or `.omit()` (best for responses); add `.strict()` when an unknown key should be a 400 (`schema-unknown-keys.md`). The table's whole insert schema accepts `role: 'admin'`; its select schema carries the password hash (`DRZ-ZOD-03`). Owner, author and tenant are added from the authenticated context **after** parsing. Server-owned also means the state a workflow moves (`published`, `status`, `approved`, `verified`, `featured`, `deletedAt`, counters and timestamps the server stamps): leave them out of a create body unless the request says this caller sets them, and list them under "Caller cannot set". The schema being replaced is not that permission: the narrowed schema is a new allow-list, and removing a field the old one accepted is a behaviour change to state in the report. |
   | How does the value travel? | JSON has no dates; a query string has only strings. Coerce in the schema, `createSchemaFactory({ coerce: { date: true } })` for bodies and `{ number: true }` for query strings, never with `new Date()` around `parse` (`DRZ-ZOD-04`). What `coerce` does to each type is `schema-coercion-pitfalls.md`. Tree § 0.3. |
   | What does the generator not know? | Formats (email, slug), trimming, cross-field rules, and the shape of a `jsonb` column: `$type<T>()` is invisible at runtime (`DRZ-ZOD-07`). Add them through the **second argument** of the generator (`DRZ-ZOD-02`); which Zod call does the check is `refine-choose-tool.md`. |

3. **Write it.** Start from `recipes.md`. Two traps belong to the generators:
   - **A callback extends and keeps nullability** (`bio: (s) => s.max(280)` stays optional and accepts `null`); **a plain schema replaces and drops it** (`bio: z.string().max(280)` becomes required and non-null). Restate `.nullish()` or `.nullable()` (`schema-optional-default.md`) or use the callback (`DRZ-ZOD-05`).
   - `createUpdateSchema` accepts `{}`, which makes `set()` throw `No values to set`: add a `.refine` that requires one key (`DRZ-ZOD-06`). `null` stays the explicit "clear this field".

   Use `.extend()` only for fields that are not columns (a plaintext `password` the server hashes); re-declaring a column there bypasses the generator (`DRZ-ZOD-02`). The handler that parses the body is a data-access function like any other: `createPost(db, { body, session })` (DRZ-CORE-03). Parsing and the 4xx body are `zod`'s: `api-objects.md` § Parsing and related methods, `errors.md` § Mapping to HTTP responses.

4. **Prove it.**

   | Check | How | Passes when |
   | --- | --- | --- |
   | Each rule, on the schema | one assertion per rule, no database needed (the cases are listed under "The tests that pin them" in recipes.md): the server-owned field rejected, `{}` rejected, `null` accepted where it clears, the date string coerced, the response without the secret, the bad `jsonb` shape rejected | they pass, and with the narrowing removed once the first one fails |
   | Refinement keys | the type check of `project.md` § 2: a refinement key that is not a column raises no runtime error, only the compiler catches it | exit 0 |
   | Scan | `bash "${CLAUDE_SKILL_DIR}/scripts/self-check.sh" .` | no `high` finding; each `candidate` read and settled |

   The scan flags hand-written duplicates outside a `*.contract.ts` file, un-narrowed generators, select schemas that keep secrets, `.extend()` over a column, date columns without coercion, untyped `jsonb`, replacements that drop `null`, update schemas that accept `{}`, and the import line of a Zod 3.25 file.

## Report

As `project.md` § 3 says, with one more line before `Checks`: `Caller cannot set: <the fields the body schema omits, e.g. role, ownerId, published>`. Also say what each schema accepts and rejects (the test output), and what stays outside the schema: the route's error format, authorization beyond "who owns this row".

## Example

`POST /posts` parses a hand-written `z.object({ slug, title, authorId, published, publishedAt })` and spreads it into `insert`: any caller can post as someone else, publish without review, and every client that sends `publishedAt` as JSON gets a 400. Rewritten: `createSchemaFactory({ coerce: { date: true } }).createInsertSchema(posts, { slug: (s) => s.regex(...) }).pick({ slug, title, publishedAt }).strict()`, the author added from the session after parsing, and a `postResponseSchema` from `createSelectSchema`. Tests cover the rejected `authorId`, the coerced date and the slug format. Cites `DRZ-ZOD-01`, `DRZ-ZOD-03`, `DRZ-ZOD-04`.

---

## Links

- [project.md](../drizzle/references/project.md)
- [v1.md](../drizzle/references/v1.md)
- [project.md](../zod/references/project.md)
- [schema-unknown-keys.md](../zod/references/rules/schema-unknown-keys.md)
- [schema-coercion-pitfalls.md](../zod/references/rules/schema-coercion-pitfalls.md)
- [refine-choose-tool.md](../zod/references/rules/refine-choose-tool.md)
- [recipes.md](references/recipes.md)
- [schema-optional-default.md](../zod/references/rules/schema-optional-default.md)
- [DRZ-CORE-03](../drizzle/references/rules/core-function-shape.md)
- [api-objects.md](../zod/references/api-objects.md)
- [errors.md](../zod/references/errors.md)
