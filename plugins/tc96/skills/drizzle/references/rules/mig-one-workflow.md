---
id: DRZ-MIG-04
title: Give each database one workflow, push or migrations
since: "0.34"
docs:
  - https://orm.drizzle.team/docs/migrations
  - https://orm.drizzle.team/docs/drizzle-kit-push
---

# Give each database one workflow, push or migrations

`push` compares the schema with the live database; `generate` compares it
with the last snapshot in `drizzle/meta`. Used on the same database, they
disagree about the current state: `push` applies a column that a pending
migration then tries to create again (`column already exists`), or a
migration is generated for something the database already has.

## Bad

```json
{
  "scripts": {
    "db:push": "drizzle-kit push",
    "db:generate": "drizzle-kit generate",
    "db:migrate": "drizzle-kit migrate"
  }
}
```

with one `drizzle.config.ts` and one `DATABASE_URL`, so the same database
gets both.

## Good

```json
{
  "scripts": {
    "db:generate": "drizzle-kit generate",
    "db:migrate": "drizzle-kit migrate",
    "db:check": "drizzle-kit check"
  }
}
```

Tests push to PGlite through `pushSchema` (`mig-push-local-only.md`); every
real database takes migrations.

## Notes

- A project still prototyping can use `push` only, then switch for good:
  `mig-push-local-only.md` Notes.
- A database that already took a `push` and now has migrations needs its
  history checked: `drizzle-kit generate` on a clean tree must propose
  nothing (`migrations.md § Checking the migration folder`).
