# File shapes

## tasks.md

The first line after the title holds the contract SHA.

```markdown
# Tasks: <slug>

Contract: <sha>

## Tree

<one tree of new and changed files, one path per line, (new) on new ones>

## Tasks

| ID | Task | Serves | Write paths | Reads | Waits for | Done when |
|---|---|---|---|---|---|---|
| T-1 | <one sentence: what the unit does> | <spec-stem>:AC-1, <spec-stem>:AC-2 | `<file>` (new), `<its test file>` (new) | `<contract file>`, `<existing file it follows>` | — | `<scoped command>` shows <result> |
```

- Task: one imperative sentence that names the unit and what it does (`PLAN-14`).
- Serves: ids `<spec file name without .md>:AC-<n>`, comma separated; `—` for a task that only joins others (a registry, a barrel).
- Write paths: one file that is not a test, its test files, and a glob only for files a tool generates (`PLAN-12`); comma separated, `(new)` after a new file. A test file sits in a folder named `test`, `tests`, `__tests__` or `e2e`, or is named `*.test.*` or `*.spec.*`.
- Reads: the files the worker opens before it writes, comma separated, never a glob (`PLAN-14`).
- Waits for: the ids of the tasks that write a file this task reads or writes, comma separated, or `—` (`PLAN-13`).
- Done when: one command in backticks and the result it shows; the command names the test files of the task and the type check (`PLAN-06`).

The waves are not written in `tasks.md`: `check_plan.py --waves <run folder>` computes them from `Waits for`. A task is in the first wave whose earlier waves hold every task it waits for.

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
| C-2 | <who may do it, or what is kept out of the answer and the log> | security | <the test that refuses, and the row of `docs/SECURITY.md` § Permissions> |

## Not applicable

- `DF-01`, `DF-02` — <why the tasks do not touch them, with the source>
- security — <why the delivery touches no permission, personal data, secret or outside input>
```

Source holds one of: `<spec-stem>:AC-n`, `D-n`, `A-n`, a project-doc rule ID, `security` (`PLAN-11`), or `placement`.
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
Security: <topic — what the delivery does to it, one per topic touched | none — why>
Decisions: <D-n one line each>
Tasks: <count> in <n> waves, widest <n>
Questions:
1. <objective question>
Defaults picked: <question number> — <default taken if no answer>
Say yes, or name what changes.
```
