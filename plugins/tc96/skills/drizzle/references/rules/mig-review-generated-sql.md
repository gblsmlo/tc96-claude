---
id: DRZ-MIG-07
title: Read every generated migration before it is applied
since: "0.34"
docs:
  - https://orm.drizzle.team/docs/drizzle-kit-generate
  - https://orm.drizzle.team/docs/migrations
---

# Read every generated migration before it is applied

`drizzle-kit generate` writes what the diff says, not what was meant. A
rename answered as "create" becomes `DROP COLUMN` plus `ADD COLUMN`; a new
`NOT NULL` column fails on a table with rows; an enum change recreates the
type. In a shell without a terminal, a rename question makes it write
nothing at all while still exiting 0. So generating and applying are two
steps with a reading in between.

## Bad

```json
{
  "scripts": {
    "db:ship": "drizzle-kit generate && drizzle-kit migrate"
  }
}
```

## Good

```json
{
  "scripts": {
    "db:generate": "drizzle-kit generate",
    "db:migrate": "drizzle-kit migrate"
  }
}
```

After `db:generate`, before anything is applied:

| Check | Passes when |
| --- | --- |
| a new file exists | `git status drizzle/` shows a new `.sql`, a new snapshot and a changed `_journal.json`; otherwise read the command's output for the prompt error |
| no data loss | no `DROP TABLE`, `DROP COLUMN`, `DROP TYPE` or `ALTER ... TYPE` the change did not ask for; one that is asked for has the yes of `project.md § 4` |
| it applies to existing rows | each `ADD COLUMN ... NOT NULL` has a `DEFAULT`, or the table is empty everywhere |
| it applies from zero | `migrate()` on a fresh PGlite database passes (`testing.md § Testing migrations`) |

## Notes

- Checked on drizzle-kit 0.31.11: with a column renamed and stdin not a
  terminal, `generate` prints `Interactive prompts require a TTY terminal`
  and exits 0 without writing a file. The person answers the prompt in a
  terminal (`project.md § 4`).
- Each failure case and what to do: `migrations.md § What generate gets wrong unless you look`.
