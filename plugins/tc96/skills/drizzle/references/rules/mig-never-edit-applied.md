---
id: DRZ-MIG-06
title: Never edit a migration a database has applied; add a new one
since: "0.34"
docs:
  - https://orm.drizzle.team/docs/migrations
  - https://orm.drizzle.team/docs/kit-custom-migrations
---

# Never edit a migration a database has applied; add a new one

`migrate` records each applied migration and skips it afterwards. An edit
to an applied file never runs where it was applied, so databases diverge
silently: fresh ones get the edited SQL, old ones keep the original. Edits
to the SQL also leave `drizzle/meta/*_snapshot.json` describing the schema
before the edit, so the next `generate` diffs from a state that no longer
exists. Hand-written SQL goes in a migration of its own.

## Bad

```sql
-- drizzle/0003_add_slug.sql, already applied in staging, edited afterwards
ALTER TABLE "posts" ADD COLUMN "slug" text NOT NULL;
CREATE UNIQUE INDEX "posts_slug_idx" ON "posts" ("slug"); -- added by hand later
```

## Good

```bash
bunx drizzle-kit generate --custom --name backfill_post_slugs
```

```sql
-- drizzle/0004_backfill_post_slugs.sql
UPDATE "posts" SET "slug" = lower(regexp_replace("title", '[^a-zA-Z0-9]+', '-', 'g')) WHERE "slug" IS NULL;
```

and an index that belongs to the schema is declared in the schema, then
generated:

```ts
import { integer, pgTable, text, uniqueIndex } from "drizzle-orm/pg-core";

export const posts = pgTable("posts", {
  id: integer().primaryKey().generatedAlwaysAsIdentity(),
  title: text().notNull(),
  slug: text().notNull(),
}, (t) => [uniqueIndex("posts_slug_idx").on(t.slug)]);
```

## Notes

- `--custom` writes an empty `.sql` plus its snapshot and journal entry
  (checked on drizzle-kit 0.31.11).
- A migration that exists only on the current branch and was applied only
  to a throwaway database can be deleted and generated again.
- The sign of an edited or hand-written migration: journal entries,
  snapshots and `.sql` files that do not match one to one
  (`migrations.md § Checking the migration folder`).
