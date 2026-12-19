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

Write a Zod schema, fix a failing one, or test one, in the API the file already
uses, with every choice decided by a `ZOD-*` rule. It ends with the schema
tests passing and the type check clean.

## References

Read the section a step names, whole, when the step is reached.

| File | Holds | Read at |
| --- | --- | --- |
| project `docs/foundations/` and `docs/stack/zod/` | the rules in force for the prefixes in `rules:`; the plugin guides below are the fallback | step 1 |
| [Zod guides](../../docs/zod/README.md) | one guide per `ZOD-*` family; the table in step 3 names the guide of each trigger | step 3 |
| [Zod migrate](../../docs/zod/zod-migrate.md) | which Zod an import path selects (§ Which Zod an import path selects); the Zod 3 forms | step 2 |
| [Schema First](../../docs/schema-first/README.md) | where a schema lives, how it changes (§ 9, `SCH-10`) and its proofs (§ 10, `SCH-11`) | step 3, row "where it lives"; step 5 |

## When this skill stops or hands over

| Case | Do |
| --- | --- |
| A question only ("is `z.coerce.boolean` safe for env?") | Find the ID in the Zod guides index and answer from its section. Write nothing. |
| Move Zod 3 code to Zod 4 | `zod-migrate`. |
| A verdict on existing schemas | No skill: rules in `docs/zod/README.md`. |
| Where the contract lives, which kind of schema, input versus answer | No skill: `docs/schema-first/README.md` (`SCH-*`). |
| Schemas generated from a Drizzle table | No skill: rules in `docs/drizzle/drizzle-zod.md` (`DRZ-ZOD-*`). |
| Route validation, 422 handler | `elysia-schema`. |
| Wiring a schema to a form | `react-hook-form` or `tanstack-form`. |
| zod is in no `node_modules`, lockfile or `package.json` | Ask: "zod is not installed here. Add `zod@^4` with `<package manager> add zod`?" Write nothing until yes. |
| The task needs another zod version | Ask: "This needs zod `<version>` (now `<installed>`). Upgrade with `<package manager> add zod@<version>`?" (`<package manager>` is the one whose lockfile is nearest; `<version>` the one the rule's `Since:` names.) |
| A change rejects data a shared schema accepts today (`SCH-10`) | Ask: "`<schema>` is used by `<consumers>`. This rejects data it accepts today. Change it, or add a new version?" |
| The project's doc for a prefix has another major version, or lists the rule in `local-changes` | Follow the project and put the difference under `Open`. |

## Steps

1. **Find the rules in force.** For each prefix in `rules:`, find the project's
   doc whose `defines:` frontmatter lists it (`grep -rlE "^defines:.*\b<prefix>\b" docs`);
   with none, the plugin guide named in References. Compare its `version:`
   major with the `@^N` of `rules:` and read its `local-changes`; a difference
   goes under `Open` and the project's doc wins. Read only the sections later
   steps name.
2. **Find the Zod.** In the package folder of the files you touch (the
   nearest `package.json`):

   | Question | How | Result |
   | --- | --- | --- |
   | What does the file import? | `grep -nE "['\"]zod(/[a-z0-9./-]+)?['\"]" <file>` | the path decides the API as Zod migrate § Which Zod an import path selects says |
   | Which version is installed? | `node -p "require('zod/package.json').version"`, else the `zod` entry of the lockfile, else the `package.json` range | a bare `"zod"` takes this major |
   | The file does not exist yet | the import line of its neighbours; none: `"zod"` | the API of that import |
   | Neighbours use both APIs | Ask: "This folder has Zod 3 and Zod 4 files. Which API should `<file>` use?" | the answer |

   Zod 4: write as the guides say. Zod 3 (`zod/v3` or a 3.x install): write
   the same schema in the Zod 3 API (the Bad forms of `ZOD-MIGRATE-01` to
   `-05`); a rule whose `Since:` line is zod 4.0 or later goes under `Open`
   and is not applied. A file on `zod/mini` uses the functional API (`ZOD-PERF-03`). A Zod 3 schema cannot nest in a Zod 4 one (Zod migrate §
   Which Zod an import path selects): a Zod 4 schema that must compose a
   Zod 3 one goes to `zod-migrate` first.
3. **Pick the rules.** Read the section of each row that matches the task.

   | Trigger | IDs | Guide |
   | --- | --- | --- |
   | where it lives, a variant of a shared schema, a change to one in use | `ZOD-ARCH-01`, `ZOD-ARCH-02`, `SCH-04`, `SCH-10` | zod-arch |
   | an object that takes outside input, unknown keys | `ZOD-SCHEMA-01`, `SCH-06` | zod-schema |
   | a tagged union, a recursive type | `ZOD-SCHEMA-02`, `ZOD-SCHEMA-04` | zod-schema |
   | env, query, form or JSON text | `ZOD-SCHEMA-03`, `ZOD-SCHEMA-07`, `ZOD-PATTERN-03` | zod-schema, zod-pattern |
   | optional, nullable, default, a record | `ZOD-SCHEMA-05`, `ZOD-SCHEMA-06` | zod-schema |
   | a custom check, a transform, two fields compared | `ZOD-REFINE-01` to `ZOD-REFINE-04` | zod-refine |
   | an id or unit that must not mix, a two-way value, a JSON Schema export | `ZOD-PATTERN-01`, `ZOD-PATTERN-02`, `ZOD-PATTERN-04` | zod-pattern |
   | the code that calls the schema, its types | `ZOD-PARSE-01` to `ZOD-PARSE-04` | zod-parse |
   | a message, a ZodError becoming a response, a form error or a log | `ZOD-ERROR-01` to `ZOD-ERROR-05`, `ZOD-OBSERVE-01` | zod-error, zod-observe |
   | built per call, large, shipped to a browser, on a hot path | `ZOD-PERF-01` to `ZOD-PERF-04` | zod-perf |

   Fixing a ZodError: read each issue's `code` and `path` (Zod error §
   Issue codes), find the field, then take the row of what the field parses
   (`invalid_type` on text from env, a query or a form: the coercion row; `invalid_union`:
   the union row; `too_small`, `invalid_format`, `custom`: the check that raised it, in
   the rule of its row; "expected a Zod schema": Zod 3 and Zod 4 mixed, `zod-migrate`).
4. **Write or fix.** Apply the rules of step 3 in the API of step 2. Change only the schemas the
   request names.
5. **Test.** Put the test beside the schema, in the project's runner.    Cases follow `SCH-11`, for each schema:
   - one valid input, asserted on the parsed output (defaults, transforms,
     trimmed or coerced values);
   - one rejected input per rule, asserted on `code` and `path` (`ZOD-ERROR-04`);
   - a type test for what callers see: `expectTypeOf<z.infer<typeof S>>()`
     for the output and `z.input<typeof S>` for the input, when the project
     has a type test tool.
6. **Prove it.** Run the commands from the package folder; the test and type
   check commands are the project's (`scripts.test`, `scripts.typecheck` of its
   `package.json`, else `bun test` and `bunx tsc --noEmit`).

   | Check | How | Passes when |
   | --- | --- | --- |
   | Tests | the project's test command, scoped to the new test files | exit 0 |
   | Types | the project's type check | exit 0 |

   A check that cannot run goes into the report as `not run`, with why.

## Report

```text
Zod: <file>: api <3|4> (<import and installed version>)
Changed: <file:line> — <what> (<ZOD-ID>)
Checks: tests <command> → <exit>; types <command> → <exit>
Assumptions: <each default picked without the person's answer>
Open: <each question asked and not answered>
Not applied: <each Zod 4-only rule left out of a Zod 3 file>
```
