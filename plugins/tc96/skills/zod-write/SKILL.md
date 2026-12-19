---
name: zod-write
description: 'Writes, fixes and tests Zod schemas (Zod 4; a file on zod/v3 keeps its API) for request bodies, query strings, env vars, webhooks and forms. Use it whenever a bug or change is about validating or parsing outside input, even if the request never says Zod: a flag read wrong ("false" counts as true), blank or non-numeric text turned into 0 or NaN, numbers arriving as strings, unknown fields accepted or saved, an async check failing with "Encountered Promise during synchronous parse", a cross-field error on the wrong form field, validation that throws instead of returning errors, a ZodError, or tests for rejected input. Not for Zod 3 to 4 upgrades (zod-migrate) or verdicts.'
tags:
  - skill
  - zod
  - validation
  - schema
rules:
  - SCH@^1
  - ZOD-MIGRATE@^1
  - ZOD-PARSE@^1
  - ZOD-SCHEMA@^1
  - ZOD-REFINE@^1
  - ZOD-ERROR@^1
  - ZOD-OBSERVE@^1
  - ZOD-PERF@^1
  - ZOD-PATTERN@^1
  - ZOD-ARCH@^1
---

# zod-write

Zod schemas sit on trust boundaries: request bodies, query strings, env vars, webhooks. A schema that looks right but coerces `"false"` to `true`, keeps an unknown key, or throws instead of returning issues is worse than no schema, because the code behind it now trusts bad data. This skill is about getting those boundary details right in Zod 4 and proving them with tests.

The full rules live in the plugin's Zod guides (`../../docs/zod/`). Each rule has an ID like `ZOD-SCHEMA-03`, a Bad and a Good example, and verified output for zod 4.6.7. You don't need to read the guides for every task — the pitfalls below cover most of the work. Open a guide section when the task touches a topic not covered here, or when you are unsure; cite the rule IDs you applied in your answer so the reviewer can check them.

## Workflow

1. **Find which Zod the file uses.** Check the import path and the installed version (`node -p "require('zod/package.json').version"`). `"zod"` on 4.x and `"zod/v4"` are Zod 4; `"zod/v3"` or a 3.x install is Zod 3, which keeps its own API — write Zod 3 there, and don't mix a Zod 3 schema into a Zod 4 one (they can't nest; that is a migration, see `zod-migrate`). `"zod/mini"` uses the functional API (`ZOD-PERF-03`). If the project uses a project-level copy of the guides (`grep -rl "^defines: ZOD" docs`), prefer it over the plugin's.
2. **Read the schema and its callers.** A schema change can break every consumer; if a shared schema starts rejecting data it used to accept, ask before changing it (`ZOD-ARCH-02`).
3. **Write or fix the schema** using the pitfalls below; open the guide for anything else.
4. **Test it beside the schema**: one valid input checked on the parsed output, and one rejected input per rule, asserting on the issue `code` and `path`, never on message text (messages change; codes and paths are the contract — `ZOD-ERROR-04`).
5. **Run the tests and the type check** (the package's `test` and `typecheck` scripts, else `bun test` and `bunx tsc --noEmit`). Report what ran and its result; if you couldn't run them, say so.

## Pitfalls that cause most Zod bugs

| Situation | Do | Why | Rule |
| --- | --- | --- | --- |
| Flags or numbers from env, query, form | `z.stringbool()` for flags; `z.string().trim().min(1).pipe(z.coerce.number())` for numbers | `z.coerce.boolean()` makes `"false"` true; `z.coerce.number()` makes `""` 0 | `ZOD-SCHEMA-03` |
| Decimal or numeric text in JSON (`"12.50"`) | check the text, then convert: `z.union([z.number(), z.string().regex(...).pipe(z.coerce.number())])` or `.pipe` stages | conversion without a check turns `""`/`"abc"` into 0 or NaN | `ZOD-SCHEMA-03`, `ZOD-PATTERN-03` |
| Object from outside input | decide unknown keys: `z.strictObject` to reject (`unrecognized_keys`), `z.object` strips, `z.looseObject` keeps | a body field like `paid: true` must not slip through | `ZOD-SCHEMA-01` |
| Variants tagged by a field | `z.discriminatedUnion("method", [...])` | clear per-variant errors; a wrong shape for the tag fails | `ZOD-SCHEMA-02` |
| JSON text (a string holding JSON) | `JSON.parse` in a `.transform`/`.pipe` stage first | `z.json()` doesn't parse strings | `ZOD-SCHEMA-07` |
| optional / nullable / default | pick on purpose; `.default` short-circuits on `undefined` | wrong pick changes the inferred type and the API | `ZOD-SCHEMA-05` |
| Untrusted input | `safeParse` and return the issues | `parse` throws through your handler | `ZOD-PARSE-01` |
| Any async `refine`/`transform` | `safeParseAsync`/`parseAsync`, and make the caller async | sync parse throws "Encountered Promise during synchronous parse" | `ZOD-PARSE-02` |
| Types | `z.infer` / `z.input` / `z.output` from the schema | a hand-written type drifts from the schema | `ZOD-PARSE-03`, `ZOD-ARCH-01` |
| Cross-field check (confirm password, date ranges) | refine on the object with `path: ["field"]`, or `ctx.addIssue({ path })` in `superRefine` | without a path the issue lands on the form root | `ZOD-REFINE-03` |
| Code that can fail inside `refine`/`transform` (DB, network) | catch it and add an issue (or return false); never let it throw | a throw escapes `safeParse` as an exception | `ZOD-REFINE-01` |
| Custom messages | the `error` param (`{ error: "..." }`), not Zod 3's `message`/`errorMap` | Zod 4 API | `ZOD-ERROR-01`, `ZOD-MIGRATE-03` |
| Errors to clients or logs | `z.flattenError` / `z.treeifyError`; never send or log raw input | issues can carry the submitted values (passwords) | `ZOD-ERROR-02`, `ZOD-ERROR-03`, `ZOD-OBSERVE-01` |
| Formats | top-level `z.email()`, `z.uuid()`, `z.url()` | `z.string().email()` is deprecated in Zod 4 | `ZOD-MIGRATE-01` |
| Schema built inside a function or per request | hoist to module scope | building a schema is the expensive part; per call it runs every time | `ZOD-PERF-01` |

## Where to look for the rest

| Topic | Guide |
| --- | --- |
| parse, async, inferred types, parse boundary | `../../docs/zod/zod-parse.md` |
| unknown keys, unions, coercion, recursion, optional/default, records, JSON text | `../../docs/zod/zod-schema.md` |
| refine, superRefine, transform, pipe, abort | `../../docs/zod/zod-refine.md` |
| messages, formatting, issue codes, locales | `../../docs/zod/zod-error.md` (§ Issue codes for the code list) |
| logging failures | `../../docs/zod/zod-observe.md` |
| branded ids, codecs, staged text parsing, JSON Schema | `../../docs/zod/zod-pattern.md` |
| performance, `zod/mini`, `z.compile` | `../../docs/zod/zod-perf.md` |
| where schemas live, evolving shared schemas | `../../docs/zod/zod-arch.md` |
| Zod 3 vs 4 differences | `../../docs/zod/zod-migrate.md` |

Each guide starts with a contents list; jump to the one rule section you need instead of reading the whole file.

Not this skill: Zod 3 → 4 upgrades (`zod-migrate`), route and 422 wiring (`elysia-schema`), forms (`react-hook-form`, `tanstack-form`), schemas generated from a Drizzle table (`docs/drizzle/drizzle-zod.md`). If zod is missing or the task needs another version, ask before installing.

## Report

End with:

```text
Zod: <file>: api <3|4> (<import and installed version>)
Changed: <file:line> — <what> (<ZOD-ID>)
Checks: tests <command> → <exit>; types <command> → <exit>
Assumptions: <defaults you picked without being asked>
Open: <questions left unanswered>
```
