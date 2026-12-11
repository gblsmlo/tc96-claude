# Search

From the manifest and the items to the facts: what the issue asks, what exists, how it works, whether it works, whether the bug reproduces, and what is already decided, written so that the contract, the plan and the delivery's document have no gap between what is asked, what exists and what will be produced. Each item of `items.json` leaves the Search with its `today`.

The reading is done by specialists that never design, and the `architect`, who designs, never reads their reports or their sessions: it reads `current-state.md`, the facts that survived the challenge, each with its source (`FAC-16`).

## 1. Areas

Choose the areas from the manifest's workspace map and the prior work:

- **The repository**: one `code-search` with focus `repository`, whenever the target has code.
- **One area per app** the issue's terms reach (`apps/web`, `apps/admin`, `apps/api`, …), and **one for the domain's packages** (`packages/core/<c>` with its stores and provider clients). A tooling or infra workspace the issue reaches is an area of its own.
- **The documents**: one `docs-search`.
- **A bug**: the areas follow the reproduction's path, from where the failure shows (the page, the route, the command of item `01`'s steps) to the code that decides the behavior; an area outside that path needs a reason in the run log.

When the issue's flow is short (a few files in each workspace it crosses), an app and the domain's packages it reaches may be one area; write why in the run log. A workspace where the issue's terms have no hit is not an area: write the search that found nothing in the run log. A target with no code for the domain yet (a new capability, a new repository) gets the repository focus only, and `docs-search` carries the reading; the repository focus's brief then also asks, for each item id, what exists today and the search that found nothing. A search agent that reads a whole monorepo runs out of turns and returns partial results; that is why each area is narrow.

## 2. Dispatch

Each agent fresh (`ISO-01`), with the brief of `isolation.md`. All of them go in one message. Only the repository focus runs tests: its brief lists every area with its scoped test commands from the manifest, and it runs them once, one after the other, because the machine holds one test run at a time; the area agents run none, so they run in parallel:

| Agent | The brief reads | Produces |
| --- | --- | --- |
| `code-search`, focus `repository` | `issue.md`, `manifest.md`, `items.json`, the areas and their scoped test commands | `<run>/search/repository.md` |
| `code-search`, focus `workspace` | `issue.md`, `manifest.md`, `items.json`, the area's paths | `<run>/search/<area>.md` |
| `docs-search` | `issue.md`, `manifest.md`, `items.json`, `<run>/prior-work/` | `<run>/search/docs.md` |

Two questions go in the repository focus's brief, because it is the only agent that runs anything:

- **Start and smoke.** Does each command of the manifest's `## Start and smoke` exist as written (the script, its `file:line`, the port and the health URL it serves)? It reads them and runs none that starts a server or the stack; the junction is the first to run them.
- **The reproduction (a bug).** Does a test the manifest's scoped commands already run, or a command the manifest names that ends on its own, exercise item `01`'s steps? If so, report its run with the others: the command, the output and whether it fails as the report says. The agent writes no test and runs no command the manifest does not name; a reproduction with no such test or command, or that needs a server or a browser, is `not-run`, with what would run it.

Every workspace brief asks, for each item id of its area, what exists today and its source. For a bug, the brief of each area on the reproduction's path also asks where the code decides item `01`'s behavior, with `file:line`: a fact about the code, never a fix.

A search brief never carries a solution, a design, the orchestrator's hypothesis, the contract or another search's report (`ISO-02`). The model is in each agent's frontmatter. Write each dispatch to `run.md` before sending it.

## 3. Claims and the challenge

Turn the reports into claims (`isolation.md`, "The challenge"). Challenge the claims a contract row or a `blocking` question will rest on, and nothing else:

- every such `negative` claim ("there is no …", "nothing decides …", "no test covers …"), with a second search agent of the same kind and area as well (`ISO-03`), whose brief adds the question the claim answers ("does anything in <area> decide X?"), never the claim or its verdict; one second agent per area carries every negative question of that area;
- what the issue asks for, read back as a list of items (`scope`);
- every row of `Asked × exists` and `Asked × documented`;
- every claim that the prior work does or does not answer the issue;
- every disagreement between a document and the code (the doc says X, the code does Y), and between two search reports, on a behavior an asked item touches;
- every debt item that may block a row (`POL-BLK`);
- for a bug, that it reproduces (or why it was not run) and where its cause is (`file:line`); a `not-reproduced` is challenged with a second agent like any negative claim (`ISO-03`).

An execution result carries its own command and output. A `works`, `fails` or `differs` is challenged when a contract row will rest on it.

## 4. The current state

Write `<run>/current-state.md` from the claims that hold, each with its source. A claim still `unproven` goes to `## Open`, never into another section.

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
| `## Start and smoke` | the repository focus: each command of the manifest that exists as written, and each that does not, with its source |
| `## Reproduction` | a bug only: the steps, the command, its output and the status of item `01`; the cause's `file:line` when the claim held |
| `## Asked × exists` | one row per item id of `items.json`: what exists today, what the documents say, what is missing, each with its source |
| `## Open` | the unproven claims, the disagreements, a `## Start and smoke` command that does not exist as written, each `missing` piece of a bug's `## Bug report`, and each `fails` or `differs` on a behavior the issue's items touch, each written as a question the decision policy settles (`contract-loop.md`) |

`current-state.md` holds facts only: no proposal, no placement, no task, no criterion. It is the input of the contract (`contract-loop.md`), of the architect's plan and of the delivery's document; none of them receives a search report.

## 5. The items' `today`

Copy each item's row of `## Asked × exists` into its `today` in `items.json`, and touch no other field (`intake.md` step 4). An item several areas report on gets one status, the first that matches: `fails` when any area's part fails, `differs` when any part differs, `exists` when every part exists, `missing` when no part exists, `partial` otherwise; `source` lists each area's evidence. The agents' `works` maps to `exists`, `differs` to `differs` and `not run` to `not-run`:

```json
"today": { "status": "missing", "source": "grep -rn \"register\" apps/web/src → no match" }
```

| `status` | When |
| --- | --- |
| `exists` | the behavior is there; `source` is its test or command when one passed, otherwise the code's `file:line` and "no test" |
| `partial` | part of it is there; `source` names the part that is missing |
| `missing` | nothing does it; `source` is the search that found nothing |
| `differs` | it is there and works, but not as the issue states it: another name, path, value or flow (`/sign-in` where the issue says `/login`); `source` names the issue's value and the code's, each with its source. A broken behavior is never `differs` |
| `fails` | it is there and is broken: its test is red, or it does not do what it claims to do |
| `reproduced` | a bug's item `01`: it failed as the report says |
| `not-reproduced` | a bug's item `01`: it ran and behaved as expected; it goes to `## Open` |
| `not-run` | it needs a server or a browser; `source` is the command that would run it |

A `today` whose claim is still `unproven` keeps its status and adds `"unproven": true`. A bug's item `01` that is `not-run` is not a claim, because nothing ran to test it: its row rests on the report, and its proof is the regression test the QA writes (`delivery.md`, Build and QA). A `not-reproduced` that holds, or a `reproduced` still `unproven`, is a `blocking` question (`POL-BLK`). Every `differs` goes to `## Open` as one question, grouped when one decision in force explains several ("the issue's names and values, or the ones in force?"), because it is an asked item with two readings.

Append the Search entry to `run.md`'s `## Handoff` (`intake.md` step 6).

Then go to the contract (`contract-loop.md`).
