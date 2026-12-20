---
name: zod-review
description: Reviews Zod schemas, their callers and tests against the ZOD and SCH rules; returns findings with file:line and rule ID and changes nothing. Not for writing or fixing (zod-write) or Zod 3 to 4 upgrades (zod-migrate).
tags:
  - skill
  - zod
  - review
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

# zod-review

Judge Zod code against the rule lines of the guides: each finding is a quoted line, a rule ID and a confirmed reason; no file changes.

## References

| File | Holds | Read at |
| --- | --- | --- |
| [Zod guides](../../docs/stack/zod/README.md) | the guide of each ID; a rule's section holds its Bad and Good forms | steps 4, 5 |
| [Zod migrate](../../docs/stack/zod/zod-migrate.md) | § Which Zod an import path selects | step 3 |
| [Schema First](../../docs/foundations/schema-first.md) | § 11, the `SCH-*` rows and their Severity | steps 5, 6 |

## When this skill stops or hands over

| Case | Do |
| --- | --- |
| A question only | Read the section of its ID (Zod guides) and answer with the ID, for the installed major (step 3 command; none: Zod 4, said so); no report. |
| Fix the findings | After the report: `zod-write`. |
| A file on Zod 3 | Judge only `SCH-*` on it; name it under `Zod 3` for `zod-migrate`. |
| Schemas made by `drizzle-zod` (`createInsertSchema`, `createSelectSchema`) | Leave them out; they are `DRZ-ZOD-*` (`docs/stack/drizzle/drizzle-zod.md`), no skill. Hand-written schemas in the same file stay in scope. |
| No file in scope imports zod | Stop after step 2; report only `Zod review` and `Verdict: stopped (no zod import)`. |
| No git | Scope: the files named only; the Read-only check: `not run`. |

## Steps

1. **Find the rules in force.** Keep `git status --short` for step 6. `grep -rlE "^defines: (SCH|ZOD-[A-Z]+)$" docs`; read only `version:` and `local-changes` of the matches. A difference: follow the project; note it under `Open`. `<guides>`: those matches, else `${CLAUDE_SKILL_DIR}/../../docs/stack/zod/zod-*.md` and `${CLAUDE_SKILL_DIR}/../../docs/foundations/schema-first.md`.
2. **Set the scope.** Files: those named; a branch or diff: `git diff --name-only <base>...HEAD`, `<base>` the one named, else `git merge-base HEAD main`, no `main`: ask "Which branch is the base?"; else the package. Keep the ones from `grep -rlE "['\"]zod(/[a-z0-9./-]+)?['\"]" --include='*.ts' --include='*.tsx' --include='*.js' --include='*.mjs' --exclude-dir=node_modules`, plus the `*.test.*` and `*.spec.*` files that import them.
3. **Set the API per file.** The import path decides (Zod migrate § Which Zod an import path selects). A bare `"zod"` takes the installed major: `node -p "require('zod/package.json').version"`, else the lockfile, else the `package.json` range; none: ask "Which zod major does `<file>` use?". The `SCH-*` rules apply to every file. On Zod 4, a `ZOD-*` rule whose `Since:` is above the installed version goes under `Not applied`.
4. **Scan.** Each hit is a candidate, not a finding:
   `grep -nE "\)\.(email|uuid|url|datetime)\(|nativeEnum|required_error|errorMap|\.merge\(|\.passthrough\(|\.format\(\)|\.flatten\(\)|reportInput|iss\.input|z\.coerce\.(boolean|number)|z\.union\(|z\.ZodType<|z\.json\(|\.parse\(" <files>`
5. **Check each schema and caller.** Read the rule lines once:

   ```sh
   grep -hE '^- \*\*`ZOD-|^\| `SCH-' <guides>
   ```

   Walk each schema, its parse calls and its tests against every line; each mismatch is a candidate too. For each candidate, open its rule's section and confirm it by the Bad form; unconfirmed: drop it. Tests: each rule a schema states has an accepted and a refused case (`SCH-11`), asserted on `code` and `path` (`ZOD-ERROR-04`).
6. **Order and prove it.** `SCH-*` by Severity (critical first), then `ZOD-*` by file and line.

   | Check | How | Passes when |
   | --- | --- | --- |
   | Findings | each has `file:line`, the line quoted, an ID, its section read | no finding without them |
   | Coverage | every file of step 2 is in `Findings` or `Pass` | none missing |
   | Read-only | `git status --short` at step 1 and now | the same |

## Report

```text
Zod review: <scope>: <n> files; api <3|4> per file (<import>, zod <version>)
Findings: <file:line> — <ID> — `<line>` — <what breaks the rule>
Pass: <file>
Not applied: <ID> — <file> (zod below Since)
Zod 3: <file> — for zod-migrate
Checks: scan <hits> → <confirmed>; tests read <files>; read-only <same | not run>
Open: <each question unanswered; each project rule that differs>
Verdict: <changes needed (<n>) | pass | stopped (<why>)>
```
