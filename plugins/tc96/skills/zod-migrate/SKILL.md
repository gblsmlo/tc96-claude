---
name: zod-migrate
description: Upgrades Zod 3 code to Zod 4, one file or a whole package, by the ZOD-MIGRATE rules, and proves no Zod 3 form is left. Not for writing new schemas (zod-write) or a verdict only.
tags:
  - skill
  - zod
  - migration
  - validation
rules:
  - SCH@^1
  - ZOD-MIGRATE@^1
  - ZOD-ERROR@^1
  - ZOD-SCHEMA@^1
---

# zod-migrate

Move the Zod code of a file or a package from the Zod 3 API to Zod 4, rule by
rule, and prove it: the `grep` of step 3 finds no Zod 3 form on the changed lines, the type
check and the tests pass, and every place whose data changes is named.

## References

Read the section a step names, whole, when the step is reached.

| File | Holds | Read at |
| --- | --- | --- |
| project `docs/foundations/` and `docs/stack/zod/` | the rules in force for the prefixes in `rules:`; the plugin guides below are the fallback | step 1 |
| [Zod migrate](../../docs/zod/zod-migrate.md) | `ZOD-MIGRATE-01` to `06`: each Zod 3 form and its replacement; § Which Zod an import path selects | steps 2, 4, 5 |
| [Zod error](../../docs/zod/zod-error.md) | `ZOD-ERROR-02` (error formatters), `ZOD-ERROR-04` (issue codes) | step 4 |
| [Zod guides](../../docs/zod/README.md) | the guide of any other `ZOD-*` ID a finding names | step 4 |
| [Schema First](../../docs/schema-first/README.md) | § 9: changing a schema in use (`SCH-10`) | hand-over table |
| [Zod schema](../../docs/zod/zod-schema.md) | `ZOD-SCHEMA-05` (`.default`), `ZOD-SCHEMA-06` (`z.record`) | step 5 |

## When this skill stops or hands over

| Case | Do |
| --- | --- |
| A question only ("what replaces `required_error`?") | Find the `ZOD-MIGRATE` ID in Zod migrate and answer with its Good form. Change nothing. |
| A new schema, or a fix with no upgrade | `zod-write`. |
| A verdict on code already on Zod 4 | No skill: rules in `docs/zod/README.md`. |
| No file imports zod | Say so and stop. |
| zod is in no `node_modules`, lockfile or `package.json` | Ask: "zod is not installed here. Add `zod@^4` with `<package manager> add zod`?" Stop until yes. |
| The install is Zod 3 and the upgrade needs Zod 4 | Ask: "This needs zod `<version>` (now `<installed>`). Upgrade with `<package manager> add zod@<version>`?" (`<package manager>` is the one whose lockfile is nearest; `<version>` is `4`.) Without the yes, migrate only on 3.25.x through the `zod/v4` import, and say so. |
| A schema to move is used by a file or package outside the request, or step 5 shows data it now rejects (`SCH-10`) | Ask: "`<schema>` is used by `<consumers>`. This rejects data it accepts today. Go ahead, or add a new version?" |
| A dependency pins zod 3 (its peer range excludes 4) | Keep on Zod 3 the files that compose its schemas, list them under `Kept on Zod 3`, and name the dependency under `Open`. |
| The project's doc for a prefix has another major version, or lists the rule in `local-changes` | Follow the project and put the difference under `Open`. |

## Steps

1. **Find the rules in force.** For each prefix in `rules:`, find the project's
   doc whose `defines:` frontmatter lists it (`grep -rlE "^defines:.*\b<prefix>\b" docs`);
   with none, the plugin guide named in References. Compare its `version:`
   major with the `@^N` of `rules:` and read its `local-changes`; a difference
   goes under `Open` and the project's doc wins. Read only the sections later
   steps name.
2. **Set the scope and the target.** Files: the ones named, or for a package
   every file that imports zod:
   `grep -rlE "['\"]zod(/[a-z0-9./-]+)?['\"]" <package folder> --exclude-dir=node_modules`.
   Read the installed version (`node -p "require('zod/package.json').version"`,
   else the lockfile, else the `package.json` range). Pick each file's target
   import:

   | Installed | Target import | Do |
   | --- | --- | --- |
   | 4.x | `"zod"` | files on `"zod/v3"` change to `"zod"` |
   | 3.25.x, the person allowed the upgrade | `"zod"` after the install | install first, then as the row above |
   | 3.25.x, no upgrade | `"zod/v4"` | `"zod"` and `"zod/v3"` files change to `"zod/v4"` |
   | any, file already on `"zod/v4"`, `"zod/mini"` or `"zod/v4/core"` | as it is | leave it |
   | 3.24 or older | none | ask the upgrade of the hand-over table; without the yes, stop |

   Nesting across APIs fails (Zod migrate § Which Zod an import path
   selects). Group the files that import each other and move a
   group whole (importers: `grep -rl` on each file name); a file outside the request that composes a schema of the
   group is the "outside the request" row of the table above.
3. **Switch the import and find the Zod 3 forms.** Change the import line of
   each file to its target, then run the Bad forms of `ZOD-MIGRATE-01` to `-05`:
   `grep -nE "\)\.(email|uuid|url|datetime|ip|cuid2?|ulid)\(|nativeEnum|\.(Enum|Values)\b|required_error|invalid_type_error|errorMap|setErrorMap|\.merge\(|\.passthrough\(|\.deepPartial\(|\.args\(|\.returns\(|\.errors\b|ZodIssueCode" <files>`. Also `grep -n` `message:` and `z.record\(` with one argument (`ZOD-MIGRATE-03`,
   `ZOD-SCHEMA-06`). Each hit is read: the rule it names is applied in step 4.
4. **Apply the replacements.** For each hit, read its rule in Zod migrate
   (any other ID: its guide, through Zod guides) and apply the Good form. `z.ZodIssueCode.<code>` becomes the string (`ZOD-ERROR-04` Notes). A hit the
   code does not confirm is left alone.
5. **Re-check silent changes.** For each file, read the rows of
   `ZOD-MIGRATE-06` and find the code each row touches, and apply the Good form. A row whose fix changes the data contract
   (`Infinity`, a UUID variant, a default) is not applied silently: name it under
   `Silent changes` and ask as the "rejects data" row says. Every row is answered:
   changed, or "not present". A place whose accepted data changes
   goes to the report, and the "rejects data" row of the table above applies
   when callers outside the files send it.
6. **Prove it.** Run from the package folder; the test and type check
   commands are the project's (`scripts.test`, `scripts.typecheck`, else
   `bun test` and `bunx tsc --noEmit`).

   | Check | How | Passes when |
   | --- | --- | --- |
   | Zod 3 forms | the `grep` of step 3 on the changed files | no hit on a changed line (`git diff -U0` shows them); a hit left is named in the report |
   | Types | the project's type check | exit 0 |
   | Tests | the project's tests, scoped to the changed files and the files that import them (`grep -rl` on the file name) | exit 0; a schema with no test gets one case per row of step 5 it touches |
   | Imports | `grep -rn "zod/v3" <changed files>` | no hit, except in a file the report lists as kept on Zod 3 |

   A check that cannot run goes into the report as `not run`, with why.

## Report

```text
Zod: <scope>: from <3.x import> to <target import> (zod <installed version>)
Changed: <file:line> — <what> (<ZOD-ID>) — one line per rule per file
Silent changes: <file:line> — <ZOD-MIGRATE-06 row> — <what the data does now>
Checks: grep → <hits left>; types <command> → <exit>; tests <command> → <exit>
Kept on Zod 3: <file> — <why>
Open: <each question asked and not answered; each dependency pinned to zod 3>
```
