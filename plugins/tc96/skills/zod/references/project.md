---
description: What to read in the project before touching a schema, what needs the person's yes, and the report shape.
docs:
  - https://zod.dev/v4/versioning
  - https://zod.dev/library-authors
---

# Project

What to read in the project before touching a schema, what needs the
person's yes, and the report shape. Shared by `zod` and `zod-review`.

## 1 Which Zod

Run the script on the files the task touches; for a file that does not exist
yet, run it on the nearest existing folder that will hold it:

```bash
python3 ${CLAUDE_SKILL_DIR}/../zod/scripts/zod_version.py <file-or-folder> [...]
```

`${CLAUDE_SKILL_DIR}` is the folder of the skill that runs the command, set
by Claude Code; the path above works from `zod` and from `zod-review`.
The script needs Python 3.8 or later and changes nothing. It prints one line
per file that imports zod, with the source as an absolute path, then a
summary line:

```text
src/routes/orders.ts: api 4 (import "zod"; zod 4.6.7 from /srv/shop/bun.lock)
1 file(s) import zod, 0 unknown
```

Imports of `"zod/compile"` and of the locale entries (`"zod/locales"`,
`"zod/v4/locales"`) are set aside; a file that imports only them is api 4.

| Exit | Means |
| --- | --- |
| 0 | every file resolved to api 3 or api 4 |
| 1 | at least one file is `api unknown` |
| 2 | wrong arguments or a path that does not exist; nothing was checked |

How the script decides; the first match wins:

| Row | Evidence | API |
| --- | --- | --- |
| 1 | the file imports `"zod/v3"` only | 3 |
| 2 | the file imports `"zod/v4"`, `"zod/mini"`, `"zod/v4-mini"` or `"zod/v4/core"` only | 4 |
| 3 | the file imports `"zod"` and `node_modules/zod/package.json`, walking up from the file, has a version | its major |
| 4 | the nearest `bun.lock`, `package-lock.json`, `pnpm-lock.yaml` or `yarn.lock` resolves one zod major | that major |
| 5 | the lockfile resolves two majors | the major of the nearest `package.json` range, else `unknown` |
| 6 | no lockfile, or no zod entry in it | the major of the nearest `package.json` range |
| 7 | a `catalog:` range, no range at all, or two import paths in one file | `unknown` |

Then, per file:

| Result | Do |
| --- | --- |
| `api 4` | Follow the rule files as written. |
| `api 3` | Follow the rule files with the Zod 3 API of `zod-3.md`. A `migrate-` rule's Bad block is the correct form in this file. Never write a Zod 4 API into it. |
| The summary says `0 file(s) import zod` | Run the script on the project root (the folder of the nearest `package.json`). Still 0: look for `zod` in that `package.json` and in `node_modules/zod/package.json`. Found: its major is the API. Not found: zod is not installed, so stop and ask as § 4 says. |
| A new file | The API of the files that import zod in the same folder; when that folder has both, the one the file will import from (the schema it extends or the module next to it); when still both, ask: "This folder has Zod 3 and Zod 4 files. Which API should `<file>` use?" |
| The import line of a new file | The specifier its neighbours use for that API. With no neighbour: `"zod"` when the installed major is the API; `"zod/v4"` for Zod 4 on zod 3.25.x; `"zod/v3"` for Zod 3 on zod 4.x. |
| `api unknown`, two import paths in one file | Ask: "`<file>` imports both `<path>` and `<path>`. Which API should it use?" Write nothing in it until answered. |
| `api unknown`, `catalog:` range or two majors | Read the version from the workspace catalog in the root `package.json` (`catalog` or `catalogs`) or from `bun pm ls zod` / `npm ls zod`, then decide as rows 3-6. |
| `api unknown`, zod not installed | Stop: adding zod needs the yes of § 4. |
| exit 2, or `python3` missing or older than 3.8 | Decide each file by hand with the table above: its import line, then `node_modules/zod/package.json`, then the lockfile, then `package.json`. |

Which entry exists in which release, from the published `exports` maps:

| Import | zod ≤ 3.24 | zod 3.25.x | zod 4.x |
| --- | --- | --- | --- |
| `"zod"` | Zod 3 | Zod 3 | Zod 4 |
| `"zod/v3"` | — | Zod 3 | Zod 3 |
| `"zod/v4"` | — | Zod 4 | Zod 4 |
| `"zod/v4-mini"` | — | Zod 4 Mini | Zod 4 Mini |
| `"zod/mini"` | — | — | Zod 4 Mini |
| `"zod/v4/core"` | — | Zod 4 core | Zod 4 core |

The subpaths stay available after 4.0.
A Zod 3 schema cannot be nested in a Zod 4 schema or the reverse:
`z.object({ a: z3.string() })` throws "expected a Zod schema" when parsed.
At runtime only a Zod 4 schema has the `_zod` property.

Signs that code was written for Zod 3, whatever it imports. In a Zod 4 file
each one is a finding of the rule in the last column:

| Sign | Rule |
| --- | --- |
| `required_error`, `invalid_type_error`, `errorMap` | ZOD-MIGRATE-03 (`rules/migrate-error-param.md`) |
| `z.string().email()` and other format methods, `z.string().ip()` | ZOD-MIGRATE-01 (`rules/migrate-string-formats.md`) |
| `z.nativeEnum`, `Schema.Enum.X`, `Schema.Values.X` | ZOD-MIGRATE-02 (`rules/migrate-enum.md`) |
| `.merge()`, `.passthrough()`, `.deepPartial()`, `err.errors` | ZOD-MIGRATE-04 (`rules/migrate-object-api.md`) |
| `z.function().args().returns()` | ZOD-MIGRATE-05 (`rules/migrate-function.md`) |
| `z.record(valueSchema)` with one argument | ZOD-SCHEMA-06 (`rules/schema-record-keys.md`) |
| `z.ZodIssueCode.custom` in `ctx.addIssue` | ZOD-ERROR-04 (`rules/error-branch-on-code.md`) |

## 2 The project's checks

| Check | How | Passes when, or do |
| --- | --- | --- |
| Strict TypeScript | `compilerOptions.strict` in the `tsconfig.json` that covers the file | `true`. When it is not, go on and name it in the report; turning it on needs the yes of § 4. When there is no `tsconfig.json`, the type check is `not run`. |
| TypeScript version | `typescript` in the nearest `package.json` | 5.5 or later; below it, name it in the report |
| Type check command | `scripts.typecheck` or a script that runs `tsc` in `package.json`, else `bunx tsc --noEmit` | it exits 0 after the change |
| Test command | `scripts.test` in `package.json`, else `bun test` | it exits 0 after the change |

## 3 Report

End every task with this block, in this order. Leave a line out only when it
has nothing to say. Lines marked "review" are written by `zod-review` only.

```text
Zod: <file or folder>: api <3|4> (<evidence from § 1>) — one line per API in scope; "assumed 4: <why>" when assumed
Changed: <file:line> — <what> (<ZOD-ID>)
Findings: <file:line> — <ZOD-ID> <severity> — <one sentence> (review; critical first)
Not applicable: <checklist row> — <why> (review)
Pre-existing: <file:line> — <ZOD-ID> <severity> — <one sentence> (review; outside the change)
Checks: scan → <exit>; type check <command> → <exit>; tests <command> → <exit>; not run: <which and why>
Assumptions: <each default picked without the person's answer>
Open: <each question asked in § 1 or § 4 and not answered yet; each rule that needs Zod 4 in a Zod 3 file (zod-3.md § Rules with no Zod 3 form)>
```

## 4 Needs the person's yes

Never do these without a yes in the conversation. Ask with the text given,
and put the question under `Open` until answered.

| Action | Ask |
| --- | --- |
| Add zod to a project | "zod is not installed here. Add `zod@^4` with `<package manager> add zod`?" |
| Change the installed zod version | "This needs zod `<version>` (now `<installed>`). Upgrade it with `<package manager> add zod@<version>`?" |
| Turn on `strict` in `tsconfig.json` | "`<tsconfig>` is not strict, which weakens Zod's types. Turn on `strict`? It may surface other type errors." |
| Upgrade a Zod 3 file that composes a schema being upgraded | "`<file>` builds on `<schema>`, which this change moves to Zod 4. Zod 3 and Zod 4 schemas cannot be nested. Upgrade `<file>` too?" |
| Fix what a review found | "The review found `<N>` findings (`<C>` critical, `<H>` high). Fix them with zod, starting with `<first finding>`?" |
| Change a shared schema in a breaking way | "`<schema>` is used by `<consumers>`. This change rejects data it accepts today. Go ahead, or add a new version?" |
