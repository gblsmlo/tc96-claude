# Stage 1: Search

The Search answers three questions, in `plan.md`: where does this work happen (`## Context`), what is true today (`## What exists`), and what will count as done (`## Contract`). It ends when the person approves the contract.

Nothing here is built or designed. The stage is finished when a reader who never saw the issue could say what will be delivered and how anyone would check it, and when every fact that answer stands on has a source.

How much work that takes depends on the issue. A change inside one folder may need the orchestrator's own lookup and one search. A change that crosses the repository needs several searches and a longer contract. Spend the effort where a wrong reading would cost the most.

## Context

A good `## Context` lets an agent start working without asking about the repository.

It says:

- the kind of issue: a feature, a task or a bug (see `### The kind of issue`);
- the target: one repository, or one domain of a monorepo, and the state of the person's checkout (its branch, and whether it has uncommitted work);
- the areas in play: the folders the issue reaches, by name;
- how to check: the scoped test, type check and lint commands of those areas, and what CI requires;
- who owns each area: which builder writes there, or that none does. A package only client apps import (client hooks, actions, a client SDK) is `frontend-builder`'s; an app or package that holds only browser tests is `qa-test-builder`'s;
- earlier work: the issues, pull requests and decisions that already touched this, one line each with its link;
- the test plan's place: the area under `test-cases/`, the feature file and the ID prefix, marked as new when the area does not exist yet;
- how to start and smoke-check the stack: install, services, migrate, seed, each app with its port, and one smoke check with its expected answer (`GET /health` → 200), each command with its source. Commands, not a script. The browser proof starts the stack this way;
- the browser tests, when the delivery changes something a person uses in a browser: the command and where the specs live.

```markdown
- **Areas in play.**
  - `packages/tooling/template`: the CLI (`src/cli.ts`, `rename.ts`), its tests and its README.
  - `packages/infra/database`: migrations and roles.
- **How to check.**
  - One workspace: `bun run --filter '<name>' test` and its `typecheck` script.
  - CI: required check `ci-ok`.
- **Owners.** `packages/tooling/*` has no builder agent today.
```

Things that go wrong:

- **Copying the issue.** The board holds it. Link it.
- **Listing the whole repository.** Name the areas the issue reaches; a map of everything helps nobody.
- **Skipping earlier work.** A search agent that does not know a pull request already tried this sends the whole plan the wrong way. Look on the board, open and closed, and in the test names, before any search. Search with the issue's nouns and their synonyms in both languages.
- **Reading an empty result as "nothing".** A board search that timed out found nothing because it did not finish. Run it again, narrower. A file a permission rule blocks (`.env*` often is) is `blocked`, with the tool's message, never "none".
- **Reading another delivery's notes.** A `.specs/<id>/` of another board id belongs to another run: list it under earlier work and read none of it.
- **Two targets.** An issue that needs two repositories or two domains is a question for the person: which one this delivery is for.
- **An area with no owner.** Say so here. It becomes a question at the stop, never a job handed to the closest builder.

On Multica, always pass `--workspace-id`: the active workspace may be another one, and the error is a plain "not found".

### The kind of issue

The kind decides what the contract looks like. On GitHub, `gh issue view` does not return the type: read it with `gh api graphql -f query='{repository(owner:"<owner>",name:"<repo>"){issue(number:<n>){issueType{name}}}}'`, then the labels.

| Kind | How to tell | What changes |
| --- | --- | --- |
| feature | what a person will use | the contract has one row per asked behavior, grouped by child feature when the issue names several (see `### Child features`) |
| task | `Work level=Task` on Multica, type `Task` or label `level:task` on GitHub | it belongs to its parent feature's delivery: continue that one, or deliver the parent when none exists. A task with no parent is an orphan: say so and stop |
| bug | type or label `bug`, or a report of behavior that worked and broke | `## Context` keeps the report by part (expected, actual, steps, environment, last version that worked), each verbatim or `missing`; the contract's first row is the reproduction |

A missing part of a bug report is a gap, never a guess. An issue that reports a break and also asks for new behavior is a feature, with a row for the break.

### Child features

A feature issue whose spec names several features, each with its own behavior (`F1. Register`, `F2. Login`…), is delivered as one delivery with one contract; its child features become sub-issues in stage 2, Plan (`delivery-2-plan`).

- `## Context` lists each child feature with its id, its name as the issue writes it, and the children it depends on, each dependency with the sentence of the issue it comes from. An order the issue does not state is marked `(proposed)`.
- The split follows the issue. A child feature the issue does not name is not added here: an asked behavior that fits no child goes to the stop as a question.
- What every child shares (an error body, the hosts, what is out of scope) is written once, for the parent, and never repeated in a child's rows.

## What exists

A good `## What exists` is a list of facts a designer can build on without opening the code again, and that a person can validate by reading it once. Each fact is one plain sentence with its id; the source, the command and its output, and whether a second agent checked it go to `verification.md`'s `## Search` under that id.

The reading is done by `code-search` and `docs-search` (`FAC-16`). They get the issue's text, `## Context` and a question; they return a report. `docs-search` has no shell: read the issues and pull requests listed under earlier work yourself, with `gh` or `multica`, and paste their text into its brief. Keep each fact in `plan.md` and its proof in `verification.md`, and drop the report.

- **Keep each search narrow.** An agent that reads a whole monorepo runs out of turns and returns half an answer. One agent for the repository's structure, one per area the issue reaches, one for the documents, is a common shape; a short flow fits in fewer.
- **One agent runs the tests.** The machine holds one test run at a time. Give the test commands to one search and tell the others to run none, so they can work in parallel.
- **Ask a question, never suggest an answer.** A brief that says "check whether X already handles this" has already designed.
- **Facts only.** No proposal, no placement, no task. Debt found on the way is a fact with its evidence, and goes to the stop as a proposed separate issue.
- **Check the start and smoke commands.** The search that runs the tests confirms each one exists as written (its script, port and health URL) and starts none of them.

For each thing the issue asks, say what exists, in one word and with its id; the source the word needs goes to its entry:

| Word | Means |
| --- | --- |
| exists | it is there; the source is its passing test, or its `file:line` and "no test" |
| partial | part of it is there; the source names the part that is missing |
| missing | nothing does it; the source is the search that found nothing |
| differs | it works, but not as the issue states it: another name, path, value or flow. The source gives the issue's value and the code's |
| fails | it is there and broken: its test is red, or it does not do what it claims |
| not run | checking it needs a server or a browser; the source is the command that would |

Keep `differs` apart from `fails`. A repository that already ships the feature under other names reads as broken when they are merged, and the contract then asks to fix what works. Each `differs` is a question at the stop, grouped when one decision in force explains several: the issue's names and values, or the ones in force?

For a bug, two more questions go to the searches: does a test the area already runs, or a command that ends on its own, show the failure (`reproduced` or `not reproduced`, with its output; a search never writes a test to find out); and where does the code decide this behavior (`file:line`, a fact, never a fix). A reproduction that needs a server or a browser is `not run`: the regression scenario will prove it.

In `plan.md`:

```markdown
- **Init with no prompts — partial.** Init already asks nothing, but it has no flag for every answer. (V1)
- **The template tests pass.** (V2)
```

In `verification.md`, under `## Search`:

```markdown
### V1 — Init with no prompts: partial

- Claim: `init` asks nothing; it takes one positional `<scope>` and one flag `--skip-db`.
- Source: `cli.ts:101`; no prompt library in `package.json`, no stdin read (`grep -rn "stdin\|prompt" src` → no match).
- Challenged: `delivery-plan`, 2026-12-12 — holds.
- Rests on it: R4.

### V2 — The template tests pass

- Command: `bun run --filter '@tc96/template' test`
- Output: `44 pass, 0 fail, 2 files`
- Challenged: not checked — nothing rests on it.
```

### Challenging a fact

Before a decision rests on a fact, `delivery-plan` tries to disprove it with evidence of its own. What is worth sending:

- the reading of the issue itself: what it asks, as a list;
- every "this does not exist" that a contract row rests on;
- every fact a question to the person rests on.

A fact nothing rests on is not challenged; its entry keeps its source and says `Challenged: not checked`, with the reason. Send a few claims at a time, at most six per dispatch and six dispatches per round: a long list runs out of turns before the report. Past that, send first what a question to the person, a `missing`, `differs` or `fails`, or a bug's reproduction rests on, and mark the rest `not checked`. A "this does not exist" is searched again by one second agent per area, carrying every such question of that area. Each result goes to the fact's entry: who challenged it, the date, `holds`, `refuted` or `unproven`, and the challenger's evidence. A disproved fact is corrected from the evidence, in its sentence and its entry, and the correction is checked once; a correction disproved again is fixed from that evidence and marked `not checked`. A fact that stays unproven is not written as a fact: it becomes a premise with its risk, or a question for the person when a row's scope depends on it.

## Contract

A good `## Contract` has one row for each thing the issue asks, and for each row a "done when" that a test or a command can check from the outside: a page, a request, a command's output.

- **Not a row:** what can be checked only by reading storage or code (how a value is stored or hashed, a table's columns, which library), and the issue's environment facts (hosts, ports). They go below the table under `Design notes from the issue`, quoted, for the `architect`.
- **One behavior, one row.** A cookie's attributes or an error body's fields are one row, not one each.
- **A bug's first row is the reproduction.** Asked: the report's expected behavior. Done when: the report's steps now give the expected result. Its regression scenario fails on the code before the fix.
- **A feature with child features groups its rows by child.** One `### <id> <name>` heading per child feature, in dependency order, over its own table; the row ids run across the whole contract (`R1`…`Rn`), so a test plan or a task cites a row without its child. Every row belongs to exactly one child.

| Column | Holds |
| --- | --- |
| `#` | a short id (`R1`), cited by the test plan and the tasks |
| Asked | the issue's own words, quoted |
| Delivery | what will exist when this row is done |
| Done when | what can be run or observed to check it |
| Decision | who decided, and how: the person's quoted words, or the reason the delivery decided on its own |

```markdown
| R4 | "The same init runs with no prompts when every answer comes from flags." | A flag for every question, and a way to accept all defaults | With every flag and stdin closed, init exits 0 and asks nothing. With a missing answer and no terminal, it exits non-zero naming the missing flag | One reading |
```

The contract says nothing about what the code does today: that lives in `## What exists`. This is what lets the section be given to the QA as it is (`FAC-12`).

Below the table: the questions and the person's answers, what is out of this delivery and where it goes instead, and what is proposed as a separate issue.

### Who decides

The delivery decides what has one reasonable reading, and writes down why. The person decides what only a person can. A point that fits neither is the person's.

| The person decides | The delivery decides |
| --- | --- |
| an asked item with two readings that change what the user sees or does | an asked item with one reading |
| a new capability, a second repository or domain | what is out of scope because the issue does not ask for it |
| who may do what, or which data is kept or removed, in `auth`, `rbac`, `tenancy`, `billing` or `data` | debt that blocks no row: proposed as a separate issue |
| a destructive migration or a data deletion | an open point that changes no row's scope: a premise with its risk |
| a breaking change to a contract consumed outside this delivery | behavior that fails today and that no row asks to change: proposed as a bug |
| a version change | placement, layers, public surface and tradeoffs: the `architect`, in stage 2, Plan |
| an unproven fact a row's scope depends on | |
| a bug that did not reproduce | |
| a `differs`: the issue's names and values, or the ones in force | |

Things that go wrong:

- **A "done when" nobody can check.** "Works well" and "is fast" are not checks. Write the command, the exit code, the thing a person sees.
- **Asking too much.** Each question stops the person. Ask what changes the delivery, with a recommendation, and decide the rest.
- **An answer without its question.** "Ok" or "Sim, os dois" means nothing to an agent that never saw the question. Keep the question next to the answer.
- **Reading an answer as an approval.** Answering the questions is not approving the contract.
- **Scope added on the way.** What the search found and the issue did not ask stays out.

## The stop

The person reads the contract once, with the questions that are theirs.

Post one signed comment on the card and write the same in the chat: the contract table, grouped by child feature when there are children, with their dependencies; the numbered questions, each with a recommendation; what the delivery decided on its own, and why; what is proposed as separate issues; and a new test-plan area, when there is one. Then end the turn and wait.

- An answer goes into the row it touches, with the person's words quoted. An answer given in the chat is copied to the card.
- An answer that leaves two readings is asked again, as one question.
- An answer that says the code does something else is a fact to challenge before the row changes.
- An answer that reaches an area no search read sends that area to a search.
- The approval is the person's words approving the contract, or the issue moved by them to the status that means approval. Record it at the top of `## Contract` with the date and their words.

After the approval, the issue's body on the board gets the scope, the "done when" list, the decisions and what is out of scope, with the original text kept under its own heading. The issues the person asked for are created. The stage ends there: the person starts `delivery-2-plan` in a new session.
