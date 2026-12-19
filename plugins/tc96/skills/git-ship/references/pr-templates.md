# PR templates

Read at step 5. Pick the template for `--for`.

- Bullets only, never paragraphs; each bullet at most 80 characters.
- A reason nobody gave is a gap, never a guess.
- A check nobody ran is "not run"; "skipped" is never "passed".
- Work that comes from an issue or is tied to one: write `Closes #<n>`.
- That keyword line is what makes GitHub close the issue on merge.
- Issue from another tracker: a Markdown link whose text is the key.
  - Right: `Dotby [AMKT-503](https://go.dotby.app/w/bondingai/91k/issues/AMKT-503)`
  - Wrong: `Dotby AMKT-503: https://go.dotby.app/…` (bare URL after the key).
  - No `Closes`: GitHub cannot close it.
- No issue: drop the Issue section (human) or the issue line (agent).

`--for human`:

```markdown
## Summary
- <what changes and why>

## Issue
- Closes #<n> | <Tracker> [<KEY>](<url>)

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
## Meta
- type: <feat | fix | refactor | …>
- scope: <scope>
- breaking: yes | no
- Closes #<n> | <Tracker> [<KEY>](<url>)
- base: <branch>
- head: <branch>

## Touches
- area: <path>  kind: schema | behavior | test | config

## Contract
- changed: <endpoint, type or table, exact name>
- unchanged: <what must keep working>

## Validation
- check: passed | failed | skipped | not run  cmd: `bun run check`
- test: passed (<n>) | failed | skipped | not run  cmd: `bun run test`
- review: <verdict> | none

## Rollout
- migration: <file> | none
- rollback: <how> | none

## Gaps
- <missing fact> (decides: author | reviewer | person) | none
```
