---
description: What to read in a project before touching Drizzle code, its checks, the report and what needs the person's yes.
docs:
  - https://orm.drizzle.team/docs/overview
  - https://orm.drizzle.team/docs/upgrade-v1
  - https://orm.drizzle.team/docs/v0-v1-changes
---

# Project

What to read in the project before touching Drizzle code, what needs the
person's yes, and the report shape. Shared by every `drizzle-*` skill.

## 1 Which Drizzle

Drizzle ships two API lines that do not compile against each other: the
`0.x` line (`npm i drizzle-orm`, the `latest` tag, 0.45.4 when this was
checked) and the `1.x` line (`@rc` or `@beta` tag, 1.0.0-rc.6 when this was
checked). The official site documents `1.x` at the same URLs, so the line
comes from the project, never from the docs. Run the script on the files or
folders the task touches:

```bash
python3 ${CLAUDE_SKILL_DIR}/../drizzle/scripts/drizzle_version.py <file-or-folder> [...]
```

`${CLAUDE_SKILL_DIR}` is the folder of the skill that runs the command, set
by Claude Code; the path above works from every `drizzle-*` skill. The
script needs Python 3.8 or later and changes nothing. It prints one line per
project (the folder of a `package.json`), then a summary line:

```text
/srv/shop: line 0.x (drizzle-orm 0.45.4 from /srv/shop/node_modules/drizzle-orm); drizzle-kit 0.31.11 from /srv/shop/node_modules/drizzle-kit; drizzle-zod 0.8.3 from /srv/shop/bun.lock; drivers: pg 8.23.1 from /srv/shop/node_modules/pg
1 project(s), 0 unknown
```

A file argument resolves to the nearest `package.json` above it. A folder
argument reports every `package.json` under it that lists a Drizzle package
or a driver, else the nearest one above it.

| Exit | Means |
| --- | --- |
| 0 | every project resolved to line 0.x or 1.x |
| 1 | at least one project is `line unknown`, or no `package.json` was found above the paths |
| 2 | wrong arguments or a path that does not exist; nothing was checked |

How each version is found; the first match wins:

| Row | Evidence | Version |
| --- | --- | --- |
| 1 | `node_modules/<package>/package.json`, walking up from the project | its `version` |
| 2 | the nearest `bun.lock`, `package-lock.json`, `pnpm-lock.yaml` or `yarn.lock` resolves one version | that version |
| 3 | the lockfile resolves several | the highest one whose line matches the `package.json` range; two lines and no range: `unknown` |
| 4 | no lockfile entry | the range in the nearest `package.json` that lists it; the tags `rc` and `beta` are 1.x |
| 5 | `catalog:`, `workspace:`, `latest` or no entry | `unknown` |

The line is the major of `drizzle-orm`: `0` is `0.x`, `1` (with or without
`-rc.N`/`-beta.N`) is `1.x`. Then:

| Result | Do |
| --- | --- |
| `line 0.x` | Follow the reference files and rules as written. |
| `line 1.x` | Read [v1.md](v1.md) first; it says which sections change and how. Never write a 0.x-only API (`relations()` from `"drizzle-orm"`, `casing` on `drizzle()`) into it. |
| `drizzle-orm not found` | Drizzle is not installed: stop and ask as § 4 says. |
| `line unknown`, `catalog:` or `workspace:` | Read the version from the root `package.json` catalog or from `bun pm ls drizzle-orm` / `npm ls drizzle-orm`, then decide as above. |
| `drizzle-kit not found` | Write code; for any migration step ask as § 4 says. |
| a driver of another dialect only (`mysql2`, `better-sqlite3`, `@libsql/client`) | The rules here are checked on PostgreSQL. Say so in the report and confirm each API in the docs of that dialect. |
| exit 2, or `python3` missing or older than 3.8 | Decide by hand: `node_modules/drizzle-orm/package.json`, then the lockfile, then `package.json`. |

Signs that code was written for the other line. In a file of the project's
line, each one is a finding of `DRZ-CORE-01` ([rules/core-version-line.md](rules/core-version-line.md)):

| Sign | Written for |
| --- | --- |
| `defineRelations`, `r.one.<table>({ from, to })`, `drizzle(url, { relations })` | 1.x |
| an RQB `where: { id: 1 }` object, `snakeCase.table(...)`, `from "drizzle-orm/zod"` | 1.x |
| `relations(table, ({ one, many }) => ...)` from `"drizzle-orm"`, `fields:`/`references:` | 0.x |
| `drizzle({ ..., casing: 'snake_case' })`, `casing` in `drizzle.config.ts`, `from "drizzle-zod"` | 0.x (`drizzle-zod` still works on 1.x, but gets no updates) |
| `drizzle/meta/_journal.json` with `drizzle/0000_*.sql` | 0.x migration layout; 1.x uses one folder per migration |

## 2 The project's checks

| Check | How | Passes when, or do |
| --- | --- | --- |
| Strict TypeScript | `compilerOptions.strict` in the `tsconfig.json` that covers the file | `true`. When it is not, go on and name it in the report; turning it on needs the yes of § 4. No `tsconfig.json`: the type check is `not run`. |
| Type check command | `scripts.typecheck` or a script that runs `tsc` in `package.json`, else `bunx tsc --noEmit` | it exits 0 after the change |
| Test command | `scripts.test` in `package.json`, else `bun test` | it exits 0 after the change |
| drizzle-kit config | `drizzle.config.ts` (or `--config` in the `package.json` scripts) | `dialect`, `schema` and `out` match the files the task touches ([migrations.md](migrations.md) § Config) |
| Migration workflow | the scripts and deploy files that run `drizzle-kit push`, `drizzle-kit migrate` or `migrate(` | one workflow per environment ([rules/mig-one-workflow.md](rules/mig-one-workflow.md)) |
| Client module | the file that calls `drizzle(` | one per process, exporting `db` and `Database` ([connection.md](connection.md) § The client module) |

## 3 Report

End every task with this block, in this order. Leave a line out only when it
has nothing to say. Lines marked "review" are written by `drizzle-review`
only.

```text
Drizzle: <project>: line <0.x|1.x> (<evidence from § 1>) — one line per project in scope
Changed: <file:line> — <what> (<DRZ-ID>)
Migration: <file written by drizzle-kit, or "none needed">; applied to <database> | not applied: <why>
Findings: <file:line> — <DRZ-ID> <severity> — <one sentence> (review; blocking first)
Checks: type check <command> → <exit>; tests <command> → <exit>; drizzle-kit generate on the result → <"no changes" or the file>; not run: <which and why>
Assumptions: <each default picked without the person's answer>
Open: <each question of § 4 not answered yet>
```

## 4 Needs the person's yes

Never do these without a yes in the conversation. Ask with the text given,
and put the question under `Open` until answered.

| Action | Ask |
| --- | --- |
| Add Drizzle to a project | "Drizzle is not installed here. Add `drizzle-orm` and `<driver>` with `<package manager> add drizzle-orm <driver>`, and `drizzle-kit` as a dev dependency?" |
| Change the installed version, or move to 1.x | "This needs `<package>` `<version>` (now `<installed>`). Upgrade it with `<package manager> add <package>@<version>`?" — for 1.x, add: "1.x changes relations, casing and the migration folder; v1.md lists what moves." |
| Apply a migration, or run `push`, against a database that is not a throwaway local one | "Apply `<migration>` to `<database from the config or env>` with `<command>`?" |
| Write a migration that drops or renames a table, a column or an enum value | "`<migration>` drops `<what>`; rows in it are lost unless they are moved first. Write it?" |
| Answer the rename prompt of `drizzle-kit generate` | "`drizzle-kit generate` asks whether `<new>` is a rename of `<old>` and needs a terminal. Run `<command>` in your terminal and answer `<rename or create>`?" |
| Edit a migration that a database has already applied | "`<migration>` is already applied to `<database>`. Editing it will not run again there. Write a new migration instead?" |
| Change `casing` on a project whose database already exists | "Changing `casing` renames every column in the next migration. Go ahead?" |
| Turn on `strict` in `tsconfig.json` | "`<tsconfig>` is not strict, which weakens Drizzle's inferred types. Turn on `strict`? It may surface other type errors." |
