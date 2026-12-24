# PR templates

Read at step 5. Pick the template for `--for`.

- Bullets only, never paragraphs; each bullet at most 80 characters, a link not counted.
- A reason nobody gave is a gap, never a guess.
- A check nobody ran is "not run"; "skipped" is never "passed".
- No attribution line (`CC-11`); the `block-pr-attribution.py` hook denies it.
- GitHub issue (`GH-12`):
  - The PR delivers it: `Closes #<n>`, so the merge closes it. Two issues:
    `Closes #42, closes #43`.
  - The PR only relates to it: `Refs #<n>`, and it stays open.
  - Wrong: `Issue: #42` or only the URL, which say neither.
- Issue from another tracker: `<board> [<id>](<href>)`, the board's name, then a Markdown
  link whose text is the id.
  - Right: `<board> [<id>](<href>)`
  - Wrong: `<board> <id>: <href>` (bare URL after the id).
  - No `Closes`: GitHub cannot close it.
- No issue: drop the Issue section (human) or the `issue:` line (agent).
- `--for agent`: every bullet is `key: value`, no sentence, so a reader finds a field
  by its heading and key. No source defines this format; it is this skill's own.

`--for human`:

```markdown
## Summary
- <what changes and why>

## Issue
- Closes #<n> (delivers it) | Refs #<n> (only relates) | <board> [<id>](<href>) (another tracker)

## Story
- <one bullet per commit, in order: what that step did>

## How to test
- <step from the request, or "gap: none given">

## Validation
- check: passed | failed | skipped | not run
- test: passed (<n>) | failed | skipped | not run
- review: <verdict and who> | none

## Risk
- <migration, flag, rollback, breaking change> | none
```

`--for agent`:

```markdown
## Intent
- why: <the reason, as given> | gap: none given
- outcome: <what is true after the merge>

## Meta
- type: <feat | fix | refactor | …>
- scope: <scope>
- breaking: yes | no
- issue: Closes #<n> (delivers it) | Refs #<n> (only relates) | <board> [<id>](<href>) (another tracker) | none
- rules: <rule IDs applied, e.g. ZOD-SCHEMA> | none
- base: <branch>
- head: <branch>

## Touches
- read-first: <path>
- area: <path>  kind: schema | behavior | test | config

## Contract
- changed: <endpoint, type or table, exact name>
- unchanged: <what must keep working>

## Validation
- check: passed | failed | skipped | not run  cmd: <`bun run test:changed` or `bun run check`>
- test: passed (<n>) | failed | skipped | not run  cmd: <scoped command>
- review: <verdict> | none

## Rollout
- migration: <file> | none
- rollback: <how> | none

## Gaps
- <missing fact> (decides: author | reviewer | person) | none
```
