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

Move a file or package from Zod 3 to Zod 4, rule by rule: no Zod 3 form left, types and tests pass, each data change named.

## References

| File | Holds | Read at |
| --- | --- | --- |
| [Zod migrate](../../docs/stack/zod/zod-migrate.md) | `ZOD-MIGRATE-01` to `-06`; § Which Zod an import path selects | steps 2, 4, 5 |
| [Zod error](../../docs/stack/zod/zod-error.md), [Zod schema](../../docs/stack/zod/zod-schema.md), [Zod guides](../../docs/stack/zod/README.md) | `ZOD-ERROR-04`; `ZOD-SCHEMA-05`, `-06`; any other ID | steps 4, 5 |
| [Schema First](../../docs/foundations/schema-first.md) | § 9 (`SCH-10`) | hand-over row |

## When this skill stops or hands over

| Case | Do |
| --- | --- |
| Question only | Answer with the Good form. |
| No file imports zod | Say so; stop. |
| zod is not installed, or the install is Zod 3 | Ask: "Add or upgrade to zod 4 with `<package manager> add zod@4`?" (manager of the nearest lockfile) Without yes, on 3.25.x use `zod/v4` only; else stop. |
| A schema is used outside the request, or step 5 shows rejected data (`SCH-10`) | Ask: "`<schema>` is used by `<consumers>`; this rejects data it accepts. Go ahead, or add a version?" |
| A dependency pins zod 3 | Keep the files composing its schemas on Zod 3 (`Kept on Zod 3`); name it in `Open`. |

## Steps

1. **Find the rules in force.** `grep -rl "^defines:" docs`; of the matches that list a prefix of `rules:`, read only `version:`, `local-changes`. A difference: follow the project; `Open`.
2. **Set the scope and the target.** Files: those named, else every file importing zod: `grep -rlE "['\"]zod(/[a-z0-9./-]+)?['\"]" <package folder> --exclude-dir=node_modules`. Installed: `node -p "require('zod/package.json').version"`, else lockfile, else `package.json`. Target per file:

   | Installed | Target | Do |
   | --- | --- | --- |
   | 4.x | `"zod"` | `"zod/v3"` files become `"zod"` |
   | 3.25.x, upgrade allowed | `"zod"` | install first, then as 4.x |
   | 3.25.x, no upgrade | `"zod/v4"` | `"zod"`, `"zod/v3"` files become `"zod/v4"` |
   | any, file on `"zod/v4"`, `"zod/mini"`, `"zod/v4/core"` | as is | leave it |
   | 3.24 or older | none | ask to upgrade; else stop |

   Zod 3 and 4 cannot nest: move importing files as one group (`grep -rl` on the file name). A file outside the request composing a schema of the group: the "used outside" row.
3. **Switch the import and find the Zod 3 forms.** Change each import, then grep the Bad forms of `ZOD-MIGRATE-01` to `-05`: `grep -nE "(^|[^z])\.(email|uuid|url|datetime|ip|cuid2?|ulid)\(|nativeEnum|\.(Enum|Values)\b|required_error|invalid_type_error|errorMap|setErrorMap|\.merge\(|\.passthrough\(|\.deepPartial\(|\.args\(|\.returns\(|\.errors\b|ZodIssueCode" <files>`. Also `grep -n message:` and `grep -nF 'z.record('` (`ZOD-MIGRATE-03`, `ZOD-SCHEMA-06`).
4. **Apply the replacements.** For each hit, apply the Good form of its rule (other IDs: Zod guides). `z.ZodIssueCode.<code>` becomes the string (`ZOD-ERROR-04`). Leave unconfirmed ones.
5. **Re-check silent changes.** Per file, answer every row of `ZOD-MIGRATE-06`: apply the Good form, or "not present". A fix that changes the data contract (`Infinity`, a UUID variant, a default) is not applied silently: `Silent changes`, and ask as the "rejects data" row says.
6. **Prove it** in the package folder: `scripts.test`, `scripts.typecheck`, else `bun test`, `bunx tsc --noEmit`.

   | Check | How | Passes when |
   | --- | --- | --- |
   | Zod 3 forms | the step 3 `grep` on changed files | no hit on a line of `git diff -U0`; a hit left is in the report |
   | Types | type check | exit 0 |
   | Tests | tests of the changed files and their importers | exit 0; no test: one case per step 5 row it touches |
   | Imports | `grep -rn "zod/v3" <changed files>` | no hit but in `Kept on Zod 3` files |

   Cannot run: `not run`.

## Report

```text
Zod: <scope>: from <3.x import> to <target import> (zod <installed version>)
Changed: <file:line> — <what> (<ZOD-ID>), one line per rule per file
Silent changes: <file:line> — <ZOD-MIGRATE-06 row> — <data now>
Checks: grep → <hits left>; types <command> → <exit>; tests <command> → <exit>
Kept on Zod 3: <file> — <why>
Open: <each question unanswered; each dependency pinned to zod 3>
```
