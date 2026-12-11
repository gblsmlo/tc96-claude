# Stage 1: Plan

The Plan answers three questions, in `plan.md`: where does this work happen (`## Context`), what is true today (`## What exists`), and what will count as done (`## Contract`). It ends when the person approves the contract.

Nothing here is built or designed. The stage is finished when a reader who never saw the issue could say what will be delivered and how anyone would check it, and when every fact that answer stands on has a source.

How much work that takes depends on the issue. A change inside one folder may need the orchestrator's own lookup and one search. A change that crosses the repository needs several searches and a longer contract. Spend the effort where a wrong reading would cost the most.

## Context

A good `## Context` lets an agent start working without asking about the repository.

It says:

- the target: one repository, or one domain of a monorepo, and the state of the person's checkout (its branch, and whether it has uncommitted work);
- the areas in play: the folders the issue reaches, by name;
- how to check: the scoped test, type check and lint commands of those areas, and what CI requires;
- who owns each area: which builder writes there, or that none does;
- earlier work: the issues, pull requests and decisions that already touched this, one line each with its link;
- the test plan's place: the area under `test-cases/`, the feature file and the ID prefix, marked as new when the area does not exist yet;
- the browser tests, when the delivery changes something a person uses in a browser: the command, where the specs live, how the stack starts.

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
- **Reading an empty result as "nothing".** A board search that timed out found nothing because it did not finish. Run it again, narrower.
- **Two targets.** An issue that needs two repositories or two domains is a question for the person: which one this delivery is for.
- **An area with no owner.** Say so here. It becomes a question at the stop, never a job handed to the closest builder.

On Multica, always pass `--workspace-id`: the active workspace may be another one, and the error is a plain "not found".

## What exists

A good `## What exists` is a list of facts a designer can build on without opening the code again. Each fact has its source next to it, and the section says which facts were checked by a second agent.

The reading is done by `code-search` and `docs-search` (`FAC-16`). They get the issue's text, `## Context` and a question; they return a report. Keep the facts and their sources, and drop the report.

- **Keep each search narrow.** An agent that reads a whole monorepo runs out of turns and returns half an answer. One agent for the repository's structure, one per area the issue reaches, one for the documents, is a common shape; a short flow fits in fewer.
- **One agent runs the tests.** The machine holds one test run at a time. Give the test commands to one search and tell the others to run none, so they can work in parallel.
- **Ask a question, never suggest an answer.** A brief that says "check whether X already handles this" has already designed.
- **Facts only.** No proposal, no placement, no task. Debt found on the way is a fact with its evidence, and goes to the stop as a proposed separate issue.

```markdown
### Checked

- **`init` asks nothing.** One positional `<scope>` and one flag `--skip-db`; no prompt library, no stdin read (`cli.ts:101`).
- **The template tests pass.** `bun run --filter '@tc96/template' test`: 44 pass, 0 fail, 2 files.

### Not checked

- How `create-*-app` tools behave: summarized from their web pages.
```

### Challenging a fact

Before a decision rests on a fact, `delivery-plan` tries to disprove it with evidence of its own. What is worth sending:

- the reading of the issue itself: what it asks, as a list;
- every "this does not exist" that a contract row rests on;
- every fact a question to the person rests on.

A fact nothing rests on is not challenged; it keeps its source under "Not checked". Send a few claims at a time: a long list runs out of turns before the report. A disproved fact is corrected from the evidence, and the correction is checked once. A fact that stays unproven is not written as a fact: it becomes a premise with its risk, or a question for the person when a row's scope depends on it.

## Contract

A good `## Contract` has one row for each thing the issue asks, and for each row a "done when" that a test or a command can check.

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
| a version change | placement, layers, public surface and tradeoffs: the `architect`, in stage 2 |
| an unproven fact a row's scope depends on | |

Things that go wrong:

- **A "done when" nobody can check.** "Works well" and "is fast" are not checks. Write the command, the exit code, the thing a person sees.
- **Asking too much.** Each question stops the person. Ask what changes the delivery, with a recommendation, and decide the rest.
- **An answer without its question.** "Ok" or "Sim, os dois" means nothing to an agent that never saw the question. Keep the question next to the answer.
- **Reading an answer as an approval.** Answering the questions is not approving the contract.
- **Scope added on the way.** What the search found and the issue did not ask stays out.

## The stop

The person reads the contract once, with the questions that are theirs.

Post one signed comment on the card and write the same in the chat: the contract table; the numbered questions, each with a recommendation; what the delivery decided on its own, and why; what is proposed as separate issues; and a new test-plan area, when there is one. Then end the turn and wait.

- An answer goes into the row it touches, with the person's words quoted. An answer given in the chat is copied to the card.
- An answer that leaves two readings is asked again, as one question.
- An answer that says the code does something else is a fact to challenge before the row changes.
- An answer that reaches an area no search read sends that area to a search.
- The approval is the person's words approving the contract, or the issue moved by them to the status that means approval. Record it at the top of `## Contract` with the date and their words.

After the approval, the issue's body on the board gets the scope, the "done when" list, the decisions and what is out of scope, with the original text kept under its own heading. The issues the person asked for are created. Then stage 2 starts.
