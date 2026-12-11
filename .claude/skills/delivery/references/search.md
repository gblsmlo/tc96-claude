# Search

From the manifest to the facts: what the issue asks, what exists, how it works, whether it works, and what is already decided, written so that the contract, the plan and the delivery's document have no gap between what is asked, what exists and what will be produced.

The reading is done by specialists that never design, and the `architect`, who designs, never reads their reports or their sessions: it reads `current-state.md`, the facts that survived the challenge, each with its source (`FAC-16`).

## 1. Areas

Choose the areas from the manifest's workspace map and the prior work:

- **The repository**: one `code-search` with focus `repository`, whenever the target has code.
- **One area per app** the issue's terms reach (`apps/web`, `apps/admin`, `apps/api`, …), and **one for the domain's packages** (`packages/core/<c>` with its stores and provider clients). A tooling or infra workspace the issue reaches is an area of its own.
- **The documents**: one `docs-search`.

When the issue's flow is short (a few files in each workspace it crosses), an app and the domain's packages it reaches may be one area; write why in the run log. A workspace where the issue's terms have no hit is not an area: write the search that found nothing in the run log. A target with no code for the domain yet (a new capability, a new repository) gets the repository focus only, and `docs-search` carries the reading. A search agent that reads a whole monorepo runs out of turns and returns partial results; that is why each area is narrow.

## 2. Dispatch

Each agent fresh (`ISO-01`), with the brief of `isolation.md`. All of them go in one message. Only the repository focus runs tests: its brief lists every area with its scoped test commands from the manifest, and it runs them once, one after the other, because the machine holds one test run at a time; the area agents run none, so they run in parallel:

| Agent | The brief reads | Produces |
| --- | --- | --- |
| `code-search`, focus `repository` | `issue.md`, `manifest.md`, the areas and their scoped test commands | `<run>/plan/search/repository.md` |
| `code-search`, focus `workspace` | `issue.md`, `manifest.md`, the area's paths | `<run>/plan/search/<area>.md` |
| `docs-search` | `issue.md`, `manifest.md`, `<run>/plan/prior-work/` | `<run>/plan/search/docs.md` |

A search brief never carries a solution, a design, the orchestrator's hypothesis, the contract or another search's report (`ISO-02`). The model is in each agent's frontmatter. Write each dispatch to `run.md` before sending it.

## 3. Claims and the challenge

Turn the reports into claims (`isolation.md`, "The challenge"). Challenge the claims a contract row or a `blocking` question will rest on, and nothing else:

- every such `negative` claim ("there is no …", "nothing decides …", "no test covers …"), with a second search agent of the same kind and area as well (`ISO-03`), whose brief adds the question the claim answers ("does anything in <area> decide X?"), never the claim or its verdict;
- what the issue asks for, read back as a list of items (`scope`);
- every row of `Asked × exists` and `Asked × documented`;
- every claim that the prior work does or does not answer the issue;
- every disagreement between a document and the code (the doc says X, the code does Y), and between two search reports, on a behavior an asked item touches;
- every debt item that may block a row (`POL-BLK`).

An execution result carries its own command and output. A `works`, `fails` or `differs` is challenged when a contract row will rest on it.

## 4. The current state

Write `<run>/plan/current-state.md` from the claims that hold, each with its source. A claim still `unproven` goes to `## Open`, never into another section.

| Section | From |
| --- | --- |
| `## Problem` | `docs-search`: the problem and the developer perspective |
| `## Structure and organization` | `code-search`: the repository focus and the structure of each area |
| `## Workspaces in play` | each area: the workspaces the issue's items reach, and the lookup hits that turned out untouched, with the evidence |
| `## Services` | `code-search`: what each unit does, how it works, what it depends on, how it runs |
| `## Tests` | the tests that cover each behavior, or "none found" with the search |
| `## Domain concepts` | both, with the term's source in the code and in the documents |
| `## History and decisions in force` | `code-search` history, `docs-search` decisions in force and prior work |
| `## References` | `docs-search`: each library or service, its pinned version, and the behavior, limits and deprecations the issue depends on |
| `## Execution` | each command, its output excerpt and its status (`works`, `fails`, `differs`, `not run`) |
| `## Debt → decisions` | each debt item, its evidence and the decision it asks for (`FAC-17`) |
| `## Asked × exists` | one row per item asked: what exists today, what the documents say, what is missing, each with its source |
| `## Open` | the unproven claims, the disagreements, and each `fails` or `differs` on a behavior the issue's items touch, each written as a question the decision policy settles (`contract-loop.md`) |

`current-state.md` holds facts only: no proposal, no placement, no task, no criterion. It is the input of the contract (`contract-loop.md`), of the architect's plan and of the delivery's document; none of them receives a search report.

Then go to the contract (`contract-loop.md`).
