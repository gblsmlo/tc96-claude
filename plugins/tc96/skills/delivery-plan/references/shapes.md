# File shapes

## tasks.md

The first line after the title holds the contract SHA.

```markdown
# Tasks: <slug>

Contract: <sha>

## Tree

<one tree of new and changed files, one path per line, (new) on new ones>

## Tasks

| ID | Task | Serves | Write paths | Waits for | Done when |
|---|---|---|---|---|---|
| T-1 | <imperative> | <spec-stem>:AC-1, <spec-stem>:AC-2 | `<path>` (new), `<glob>` | — | `<scoped command>` shows <result> |
```

- Serves: ids `<spec file name without .md>:AC-<n>`, comma separated.
- Write paths: files or globs, comma separated; `(new)` after a new file.
- Waits for: task ids, comma separated, or `—`.
- Done when: one command in backticks and the result it shows; the command names the test files of the task and the type check (`PLAN-06`).

## decisions.md

```markdown
# Decisions: <slug>

## D

| ID | Decision | Used by |
|---|---|---|
| D-1 | <one fact, one sentence> | <spec:AC-n, T-n> |

## A

| ID | Question | Answer | At |
|---|---|---|---|
| A-1 | <question sent to the person> | <the answer> | stop 1 |
```

## criteria.md

```markdown
# Criteria: <slug>

| ID | Row | Source | How checked |
|---|---|---|---|
| C-1 | <sentence that can be false> | <spec-stem>:AC-1 | <command, or file and what to read> |

## Not applicable

- `DF-01`, `DF-02` — <why the tasks do not touch them, with the source>
```

Source holds one of: `<spec-stem>:AC-n`, `D-n`, `A-n`, a project-doc rule ID, or `placement`.
A rule family cited anywhere in `criteria.md` or `tasks.md` is settled whole: each of its IDs is a row's Source or is listed under Not applicable.
How checked, for a `<spec-stem>:AC-n` row: `bun run bdd --tags "@spec-<spec-stem> and @AC-n"` passes.

## Stop 1 message

One message, these lines in this order.

```text
Outcome: <what the person gets, one sentence>
Capability: <name> — <folder>
Examples: <n> in <n> rules — <feature file path, one per spec>
Suggested requirements: <n>
- <requirement> — suggested — <source>
Deviations from search.md: <request word vs code word, or none>
Interface per screen:
- <screen> — copies <existing screen file>   |   <screen> — no example: question below
Decisions: <D-n one line each>
Tasks: <count>
Questions:
1. <objective question>
Defaults picked: <question number> — <default taken if no answer>
Say yes, or name what changes.
```
