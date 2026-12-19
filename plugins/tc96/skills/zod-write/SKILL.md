---
name: zod-write
description: Writes, fixes and tests Zod schemas (Zod 4; a file on zod/v3 keeps its API). Use for a body, query, env or provider schema, a ZodError or its tests. Not for Zod 3 to 4 upgrades (zod-migrate) or verdicts.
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

Write, fix or test a Zod schema in the file's API, each choice decided by a `ZOD-*` rule.

## References

| File | Holds | Read at |
| --- | --- | --- |
| [Zod guides](../../docs/zod/README.md), [Zod error](../../docs/zod/zod-error.md) | one guide per family; § Issue codes | step 3 |
| [Zod migrate](../../docs/zod/zod-migrate.md) | § Which Zod an import path selects | step 2 |
| [Schema First](../../docs/schema-first/README.md) | the `SCH-*` sections | steps 3, 5 |

## When this skill stops or hands over

| Case | Do |
| --- | --- |
| A question only | Answer from the rule section. |
| A verdict, a contract's home, schemas from a Drizzle table | No skill: Zod guides, Schema First, `docs/drizzle/drizzle-zod.md`. |
| A route, a 422 handler; a form | `elysia-schema`; `react-hook-form`, `tanstack-form`. |
| zod is not installed, or the task needs another version | Ask: "Add or upgrade to zod `<version>` with `<package manager> add zod@<version>`?" (manager of the nearest lockfile; version: the rule's `Since:`) Stop until yes. |
| A change rejects data a shared schema accepts (`SCH-10`) | Ask: "`<schema>` is used by `<consumers>`; this rejects data it accepts. Change it or add a version?" |

## Steps

1. **Find the rules in force.** `grep -rl "^defines:" docs`; of the matches that list a prefix of `rules:`, read only `version:`, `local-changes`. A difference: follow the project; `Open`.
2. **Find the Zod.** In the nearest `package.json` folder:

   | Question | Do |
   | --- | --- |
   | The file's import | `grep -nE "['\"]zod(/[a-z0-9./-]+)?['\"]" <file>`: the path decides the API (Zod migrate § Which Zod an import path selects); bare `"zod"`: installed major |
   | Version | `node -p "require('zod/package.json').version"`, else lockfile, `package.json` |
   | New file | its neighbours' import, else `"zod"`; they differ: ask which API |
   | Zod 3 (`zod/v3`, 3.x) | write the Bad forms of `ZOD-MIGRATE-01` to `-05`; other rules `Since:` zod 4.0+: `Not applied` |
   | `zod/mini` | functional API (`ZOD-PERF-03`) |
   | A Zod 4 schema must compose a Zod 3 one | they cannot nest: `zod-migrate` first |

3. **Pick the rules.** Open the section of each matching row (`ZOD-<FAMILY>-nn` is in `zod-<family>.md`):

   | Trigger | IDs |
   | --- | --- |
   | where it lives, a variant, a change in use | `ZOD-ARCH-01`, `-02`, `SCH-04`, `SCH-10` |
   | an object with outside input, unknown keys | `ZOD-SCHEMA-01`, `SCH-06` |
   | a tagged union, recursion | `ZOD-SCHEMA-02`, `-04` |
   | env, query, form or JSON text | `ZOD-SCHEMA-03`, `-07`, `ZOD-PATTERN-03` |
   | optional, nullable, default, record | `ZOD-SCHEMA-05`, `-06` |
   | a custom check, a transform, two fields | `ZOD-REFINE-01` to `-04` |
   | a branded id, a two-way value, a JSON Schema export | `ZOD-PATTERN-01`, `-02`, `-04` |
   | the caller, types | `ZOD-PARSE-01` to `-04` |
   | a message, ZodError response, log | `ZOD-ERROR-01` to `-05`, `ZOD-OBSERVE-01` |
   | built per call, large, in a bundle, a hot path | `ZOD-PERF-01` to `-04` |

   Fixing a ZodError: read each issue's `code` and `path` (§ Issue codes). `invalid_type` on text: the env row; `invalid_union`: the union row; other codes: the row of the check that raised it; "expected a Zod schema": `zod-migrate`.

4. **Write or fix** by step 3 in step 2's API; only schemas named.
5. **Test** beside the schema (`SCH-11`), per schema:
   - one valid input, on the parsed output;
   - one rejected input per rule, on `code` and `path` (`ZOD-ERROR-04`);
   - a type test if the project has one: `expectTypeOf<z.infer<typeof S>>()`, `z.input<typeof S>`.
6. **Prove it** in the package folder: `scripts.test`, `scripts.typecheck`, else `bun test`, `bunx tsc --noEmit`.

   | Check | How | Passes when |
   | --- | --- | --- |
   | Tests | the test command on the new tests | exit 0 |
   | Types | the type check | exit 0 |

   Cannot run: `not run`.

## Report

```text
Zod: <file>: api <3|4> (<import and installed version>)
Changed: <file:line> — <what> (<ZOD-ID>)
Checks: tests <command> → <exit>; types <command> → <exit>
Assumptions: <each default picked unasked>
Open: <each question unanswered>
Not applied: <each Zod 4-only rule left out of a Zod 3 file>
```
