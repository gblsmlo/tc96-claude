---
id: DRZ-MIG-02
title: Change shared databases with generate, then migrate
since: "0.34"
docs:
  - https://orm.drizzle.team/docs/migrations
  - https://orm.drizzle.team/docs/drizzle-kit-generate
  - https://orm.drizzle.team/docs/drizzle-kit-migrate
---

# Change shared databases with generate, then migrate

Staging, production and any database more than one person uses change only
through migration files: `drizzle-kit generate` writes the SQL, a person
reads it and commits it, and `drizzle-kit migrate` (or `migrate()`) applies
the files not yet recorded in `drizzle.__drizzle_migrations`. Every change
is in git, reviewed, and applied in the same order everywhere.

## Bad

```yaml
# .github/workflows/deploy.yml
- run: bunx drizzle-kit push
  env:
    DATABASE_URL: ${{ secrets.PRODUCTION_DATABASE_URL }}
```

## Good

```bash
# on the developer's machine, after changing the schema
bunx drizzle-kit generate --name add_post_status
git add drizzle/ && git commit -m "feat(db): add post status"
```

```yaml
# .github/workflows/deploy.yml
- run: bunx drizzle-kit migrate
  env:
    DATABASE_URL: ${{ secrets.PRODUCTION_DATABASE_URL }}
```

## Notes

- Read the generated file before committing it: `mig-review-generated-sql.md`.
- A deploy with no step that can run a CLI applies them at boot: `mig-migrate-at-boot.md`.
- Running `migrate` against a database that is not a throwaway one needs the
  person's yes (`project.md § 4`).
