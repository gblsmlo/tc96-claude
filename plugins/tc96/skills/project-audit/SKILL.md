---
name: project-audit
description: 'Audits an existing TypeScript monorepo, read-only, against the tc96 adoption levels, from the least to the most impact: L1 installed (AGENTS.md, CLAUDE.md, settings, template docs), L2 current (projections at their origin version), L3 tooling (Bun, scripts, formatter, linter, git hooks, CI, cucumber-js, declared workspace dependencies), L4 stack (REQUIREMENTS.md, stack reviews), L5 architecture (STRUCTURE.md, capability catalog, mono-review), L6 enforced (import checks in CI). Returns the level reached, the next step and the next pull request; lays out gains and losses where the project does a thing its own way, for the person to decide. Use when someone asks where a project stands against the harness, what is missing to adopt it, or what to migrate next: "audit this repo against tc96", "what level is tc96-mono at", "what do we do next to adopt the template". Not for writing the fixes (new-project.sh, mono-write) or reviewing one diff (mono-review).'
rules:
  - TOOL@^1
  - DOC@^1
  - ARCH@^1
---

# project-audit

Tell where a monorepo stands against the tc96 harness and what comes next, changing nothing. The levels are cumulative: a level counts only when every check of it and of the levels below passes, so there is always one next step.

## References

| File | Holds | Read at |
| --- | --- | --- |
| [scripts/audit.sh](scripts/audit.sh) | every check a command can settle, one line each | step 2 |
| [references/tradeoffs.md](references/tradeoffs.md) | gains and losses of each `decide` key | step 3 |
| [references/monorepo-files.txt](references/monorepo-files.txt), [references/denies.txt](references/denies.txt) | what a new monorepo gets; kept equal to the templates by `tests/audit.sh` | never by hand |

## Levels and statuses

| Level | Name | Phase of the migration |
| --- | --- | --- |
| L1, L2 | Installed, Current | docs: one pull request, no code |
| L3 | Tooling | one pull request per `tool.*` change |
| L4 | Stack | `REQUIREMENTS.md`, then one pull request per stack review |
| L5 | Architecture | boundaries first (aliases, generic packages, doors), then one capability per pull request through `mono-write` |
| L6 | Enforced | cycle check, then path rules one layer at a time, as errors |

`pass` holds · `fail` says what to change · `decide` the project does it its own way · `judge` a review skill settles it, then a record keeps it · `skip` does not apply.

## Steps

1. **Find the root.** The folder whose `package.json` has `workspaces`; else the one named. Keep `git status --short` for step 6.
2. **Run the checks.** `bash "${CLAUDE_SKILL_DIR}/scripts/audit.sh" --target <root>`. Keep its output whole; it ends with `Level`, `Checks` and `Next`.
3. **Lay out each `decide`.** For each line, read its row in [tradeoffs.md](references/tradeoffs.md), fill in what this project uses, and ask the person one question per key: keep the project's way or move to the harness's. The person decides; never pick for them. Draft the decision record of the answer, with the line `Audit: <key>`, as in [tradeoffs.md](references/tradeoffs.md) § "The record". Write nothing.
4. **Judge only the next level.** A `judge` line runs only when its level is the next one (every level below passes). Then run each skill it names in review mode on the whole repository (`react-review`, `tanstack-review`, `zod`, `drizzle-query`, `drizzle-schema`, `elysia` for `stack.review`; `mono-review` for `arch.review`) and count the critical findings: none, the check passes; draft its review record with the line `Audit: <key>`, as in [tradeoffs.md](references/tradeoffs.md) § "The review record", for the person to merge. A `judge` line of a higher level stays `pending`.
5. **Name the next pull request.** From `Next` and the phase table above: what it changes, which checks it turns to `pass`, and that it holds no behavior change (`TOOL-11`). For L1 and L2 the command is `bin/new-project.sh --monorepo --dry-run --target <root>` of the tc96-claude repository, then without `--dry-run`, merging by hand every file it skips that the template also has; never `--force` on `AGENTS.md` or `.claude/settings.json`.
6. **Prove it read-only.** `git status --short` equals step 1's.

## Report

```text
Project audit: <root>
<the lines of audit.sh, each judge line replaced by its result or "pending">
Level: L<n> (<name>)
Decisions to take: <key> — keep <project's tool> or move to <harness's>: gains … losses … | none
Next: <key> (<status>) — <what to change>
Next pull request: <phase> — <what it changes> — turns <keys> to pass
Read-only: <same | changed: files>
```
