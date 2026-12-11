# Builder, Validation and Review, Delivery

Every dispatch below follows `isolation.md`: fresh agents, briefs of files, the author never the judge, claims challenged before they enter the plan.

## The browser proof

A feature a person uses in the browser is not delivered until a real browser walked it once, through the real server, with a session. The browser proof is kept cheap by its size and by how it runs, never by skipping it.

| Rule | What it means |
| --- | --- |
| Only what needs a browser | The browser proves what a simulated DOM or a mocked runtime cannot: real focus and keyboard, navigation between pages, and the chain browser → app server → api with a signed-in session. Everything else stays in `*.acceptance.test.ts`. |
| One journey file per feature | `<feature>.e2e.ts`, in the folder the manifest names. One `test` per scenario of the test plan at level `e2e`, at most five, sharing one sign-in. A second file needs a reason in `plan.md`. |
| State through the api or the seed | Data is prepared by api calls or the repository's seed and fixtures, never by clicking through other screens. Sign-in uses the repository's stored session when it has one. |
| Only the feature's file runs | The repository's e2e command with the file path, one worker, no retries, trace and screenshot on failure only. The whole suite belongs to CI. |
| Once, alone, with a ceiling | At the junction, with no agent running. The stack starts for this run and stops after it. The run has a ceiling: 5 minutes and five tests per file, a proposed default until the history below has ten runs of the repository; over it is a finding against the spec's size, never a skip. |
| A red test is rerun once | Only the failed `test`, once, to tell a flaky test from a defect. Both are findings. |

Every browser run, the rerun included, appends one line to `<repo>/.specs/e2e-history.jsonl`, outside any run folder and the worktree, so it survives both:

```json
{"date":"<ISO date>","repo":"<owner>/<repo>","run":"<board_id>","files":["<path>/<feature>.e2e.ts"],"tests":4,"attempt":"first","result":"pass","stack_start_s":48,"spec_s":71,"total_s":119,"failed":[]}
```

`result` is `pass`, `fail` or `flaky` (red, then green on the rerun). At each stop where the browser proof ran, report the repository's run count, median and slowest `total_s`. Once the repository has ten runs, propose a new ceiling from them; the person decides it, and the value goes to the run log with their words.

A repository rule that forbids running or writing e2e is recorded as a divergence in the run log; the browser proof still runs. Only the person's words in the chat waive it for one run, and the waiver is written to `proofs.md` and to the pull request body.

## Builder

The Builder turns the approved plan into a test plan, the delivery's documents and the code. Its parts are the Test Plan, the Specs, the Metrics, the Artifacts and the Implementation.

- **The contract between the stages is `acceptance.md`**, written and approved in the Plan stage. The Builder follows it and asks the person nothing; it stops only for a divergence that touches it (`### Divergence`).
- **A missing input goes back to the Plan.** Without an approved `acceptance.md` or the manifest's `## Test plan`, the Builder does not start (`FAC-15`).
- **The test plan is the project's record.** It lives in `test-cases/` and is committed; everything else the Builder writes for planning lives in `.specs/<board_id>/` at the repository root, outside git (`FAC-11`).

| Input, from the Plan stage, in `.specs/<board_id>/` | Used by |
| --- | --- |
| `acceptance.md`: each row's asked item, "done when" and decision | the test plan, `qa-test-builder`, the coverage check, `architect`, the board |
| `manifest.md`, its `## Test plan`: the area under `test-cases/`, the feature file and the ID prefix | the test plan |
| `contract.md`, `manifest.md`, `plan/current-state.md` | `architect` |

| Output | Where | In git |
| --- | --- | --- |
| The test plan | `test-cases/<area>/<feature>.md`, and its line in the folder's index | yes |
| The technical plan | `.specs/<board_id>/plan.md` | no |
| The document, only for a `story` or a `feature` (for a `spec`, `plan.md` is the spec) | `.specs/<board_id>/<story\|feature>.md` | no |
| The tasks, written by `architect` with the plan | `.specs/<board_id>/tasks.md` | no |
| The story and the acceptance criteria | the issue's body on the board | no |
| One sub-issue per task, with its criteria and scenario IDs | the board | no |
| The contract, the code and the tests | the branch `<board_id>` | yes |

1. **Branch.** From the target repository's root, create the worktree of this run, so the code never lands on another feature's branch (`FAC-06`) and stays inside the session's working directory (`FAC-18`):

   ```bash
   bash <this skill>/scripts/worktree.sh <board_id> <default>
   ```

   The script fetches `origin/<default>`, adds `.claude/worktrees/<board_id>` on the branch `<board_id>` and prints its path; record it in the run log.
2. **Test Plan.** Dispatch `qa-test-builder` in test-plan mode with `acceptance.md`, the manifest's `## Test plan`, the repository's `test-cases/` index and the feature file when it exists, and the worktree's absolute path. It runs `test-management` in write mode: one scenario per criterion, plus the error, the limit and the security rule each criterion implies, each with a stable ID, its origin (the `acceptance.md` row), type, level, priority and tags, and an empty proof listed as a gap. It follows the format the repository's `test-cases/` already uses, writes only under `test-cases/`, and commits that alone on `<board_id>`: `test(<area>): add the test plan for <feature>`. Record the SHA in `run.md` as `Test plan commit:`.
3. **Coverage.** From the repository root, check that the test plan and `acceptance.md` cover each other:

   ```bash
   bash <this skill>/scripts/coverage.sh .specs/<board_id>/acceptance.md <worktree>/test-cases/<area>/<feature>.md
   ```

   Exit 0 goes on. Exit 1 prints each `uncovered` row and each `orphan` scenario; they go back to step 2, once, and a row still uncovered after that is a divergence. Exit 2 is a missing file or a test plan with no origin column, back to step 2. `acceptance.md` never changes here.
4. **Specs, Metrics, Artifacts and the tasks.** Dispatch `architect` in Builder mode with `acceptance.md`, `contract.md`, `manifest.md`, `plan/current-state.md` and the test plan, never a search report (`FAC-16`). It writes `.specs/<board_id>/plan.md` (capability, model, layers, flow, placement, public surface, responsibilities, contract, indicators, proofs, tradeoffs, open items), `.specs/<board_id>/tasks.md` and the contract files in `packages/core/<domain>`.
   - **The spec.** When `contract.md`'s `## Document` chose `spec`, `plan.md` is the spec: what each consumer codes against (the contract's shapes, errors and invariants) is in it, and no other spec is written.
   - **Proofs** copy each scenario's level from the test plan; the test plan owns it. A level the architect disagrees with goes to its gaps, with the reason, and becomes a claim in step 6.
   - **Indicators** are the Metrics: each risk with what to measure, the command and the target. The Junction measures them.
   - **The tasks** come from `## Responsibilities`: small tasks in phases (setup, foundation, one per group of criteria, polish), each with its ID (`T1`, `T2`…), its done-when line, the scenario IDs it closes, its agent, its write paths and its dependencies, so no task has two builders; then the check tasks the Junction closes (tests, type check, lint, the browser proof, the indicators).
   - **The contract commit** is the Artifact the QA's worktree is cut from: the contract files alone on `<board_id>`, `feat(<domain>): add the <feature> contract`. Record its SHA in `run.md` as `Contract commit:`. A delivery with no contract in code (the contract is a command's questions and flags, stated in `plan.md`) records `Contract commit:` as the test plan commit. A contract the architect changes later is a new commit, recorded the same way.
5. **The document.** Only when `contract.md`'s `## Document` chose `story` or `feature`: dispatch `doc-writer` with `doc-story` or `doc-feature` and `acceptance.md`, `plan.md` and the test plan. It writes `.specs/<board_id>/<story|feature>.md` as Draft and marks every gap; it gets no search report and no summary of the Plan stage's conversation. With `spec` or `tasks` only, skip this step.
6. **The challenge.** Send `claim-challenger` the claims the plan makes: each fact about the code the plan rests on; each indicator has a command that measures it; each level the architect disagrees with. Correct what is refuted. A level change that holds goes into `qa-test-builder`'s acceptance brief in step 8, which proves the scenario at that level and updates its level in the test plan in the same commit. An `unproven` claim that touches `acceptance.md` is a divergence; any other becomes a premise with its risk in `plan.md`'s open items.
7. **Board.** Through `board-multica` or `board-gh`, read every write back before the next (`BMC-07`, `BGH-06`):
   - **The issue body** keeps what the Plan stage wrote and gains two things: `## Story`, the story the document states (for a feature, its summary; for a spec or `tasks` only, `plan.md`'s `## Capability` in one paragraph), and, in the `## Done when` the Plan stage wrote, each criterion's scenario IDs. Nothing else in the body changes. Use `--no-start` on Multica.
   - **One sub-issue per task, never per batch or per agent**, unless the argument says `--subissues phase`: then one sub-issue per phase, with its tasks as a checklist in its body, and the `## Tasks` table points each task to its phase's sub-issue. Each is a Task under the issue, with the issue's capability, the `kind:*` of its agent's discipline, status `backlog`, and under `## Done when` the task's done-when line and the criteria and scenario IDs it closes.
   - **The title is for a person: it says what exists when the sub-issue closes.** `[<CAP>][<KIND>] <the delivered result, in plain words> [<issue key>]`. Write the result a reader can see or check, not the work the agent does. Never put a task or phase code (`T5`, `P2`), a requirement or scenario ID or a file path in it; those stay in `tasks.md` and the `## Tasks` table.

     | Not this | This |
     | --- | --- |
     | `P2·T5 Show the search trigger in the shell header` | `Search button in the top bar of every workspace page` |
     | `T1 Write the acceptance tests` | `Tests that prove each search rule` |
     | `T14 Run the admin typecheck` | `Admin type check passes with the search included` |
   - **The phase on the board.** On Multica, pass `--stage <phase number>` at create when the issue's assignee is not an agent; with an agent assignee, omit it, because a finished stage wakes that agent. On GitHub, the sub-issues of one phase are created in task order, and each phase after the first is `--blocked-by` the last task of the phase before it.
   - **A `## Progress` section in the issue body**, after `## Out of scope`: the current stage, then one heading per phase with its count and one checkbox per task.

     ```markdown
     ## Progress
     Stage: Builder · 2026-11-22

     ### Phase 1 · Foundation (0/4)
     - [ ] ST-88 Tests that prove each search rule
     - [ ] ST-89 Seven record types searchable, in a fixed order
     ```

   - **The task map in `run.md`**, under `## Tasks`: one row per task with its phase, agent, sub-issue identifier, status and evidence (commit SHA, or the `proofs.md` entry for a check task). `board-sync` mirrors this table and nothing else; a task missing from it does not reach the board.

   The step is complete only when the count of sub-issues equals the count of tasks in `tasks.md` (or of phases, with `--subissues phase`); a missing one is retried once and then reported, never skipped.
8. **Implementation.** The session's working directory must be the target repository: the builders work in the `<board_id>` worktree and `qa-test-builder` in its own, both under the repository's `.claude/worktrees/`. If it is not, stop: moving the delivery to a session opened in the right folder needs the person's words (`FAC-13`). Cut the QA's worktree from the contract commit, from the repository root:

   ```bash
   bash <this skill>/scripts/qa-worktree.sh <board_id> <contract commit>
   ```

   It adds `.claude/worktrees/<board_id>-qa` on the branch `<board_id>-qa`, at the contract commit: the test plan, the contract files and nothing a builder writes, because the builders commit to `<board_id>` only. Record its path in the run log. Do not dispatch `qa-test-builder` with `isolation: "worktree"`: that worktree is cut from the default branch on origin, which does not hold the contract commit.

   Then, with `<board_id>` at the contract commit, dispatch in one message, each fresh:

   | Agent | Brief | Writes |
   | --- | --- | --- |
   | `backend-builder` | its tasks, `plan.md`, the excerpts of the document or the plan the tasks cite, the project's check commands | `packages/core/<domain>` outside the contract files, the stores and tables in `packages/infra/database`, the provider clients in `packages/infra/<provider>`, `apps/api` |
   | `frontend-builder` | its tasks, `plan.md`, the document's excerpts, the project's check commands | client routes, features and Hooks |
   | `frontend-ui-builder` | the base components `plan.md` lists, the document's excerpts | the UI folder |
   | `qa-test-builder`, acceptance mode | `acceptance.md`, the test plan, the level changes step 6 upheld, `plan.md`'s `## Contract` and `## Public surface` copied into the brief, the manifest's browser-test lines (the e2e folder, how the stack starts, the seed and fixtures, the stored session), the contract files, and the QA worktree's absolute path as the only folder it works and commits in, nothing else | acceptance tests named after their scenarios, committed on `<board_id>-qa` |

   Skip an agent whose layer `plan.md` does not touch, and write why in the run log. `frontend-builder` depends on `type App`, which the contract commit already exports, so it does not wait for `backend-builder`. A brief never carries another agent's report, and `qa-test-builder` never gets a task, a diff, a builder's branch, `contract.md`, `plan/current-state.md` or the whole plan (`ISO-02`, `FAC-12`).
9. **Commit per task.** Each builder makes one commit per task, after running the project's check commands (type check, lint, the tests of its paths). The gate of a builder's task also fails when its diff touches a path outside its write paths, a contract file, an acceptance test or `test-cases/` (`git diff --name-only`), or adds a public export `plan.md` does not list under `## Public surface`.
10. **Board, per task, never per agent.** When an agent is dispatched, its tasks go to `in_progress` in the `## Tasks` table of `run.md`. When its report names a task's commit, that task goes to `in_review` with the SHA as its evidence. Run `board-sync` once at the end of the stage: it moves each sub-issue, writes its `## Evidence`, and ticks its box in the issue's `## Progress`.

### Divergence

The Builder's only stop. An agent that finds something it cannot do by the plan stops and says so; the orchestrator sorts it:

| The divergence | Goes to | The build |
| --- | --- | --- |
| A write path, a public export, a placement or a contract change that keeps every `acceptance.md` row's delivery and "done when" | `architect`, who decides by the plan and records it with its reason | goes on, without asking |
| A row of `acceptance.md` that cannot be delivered as written: the code does not allow it, its "done when" cannot be checked, a premise of the Plan stage does not hold, a contract consumed outside this delivery would break, or a version changes | the person: one signed comment `**[tc96:delivery · Builder · divergence]**` with the row, the evidence and the factory's proposal, and the same in the chat | waits for the person's words |

On the person's answer, `acceptance.md` changes with their quote, and steps 2 to 7 run again over the changed rows only. Every divergence, decided by the architect or by the person, is written to `run.md`'s `## Changes after stop 1`: it is a review trigger at Ship.

## Junction

1. **Join.** After every agent finished, from the repository root run `bash <this skill>/scripts/join.sh <board_id>`: it merges `<board_id>-qa`, the QA's branch, into `<board_id>`, fast-forward when possible, otherwise with a merge commit. Exit 3 is a conflict, already aborted, with the paths printed: two agents wrote the same path, a plan defect sent to `architect`, never resolved by hand.
2. **Unit and integration.** Run the project's test command, type check and lint once on HEAD: the acceptance tests of `qa-test-builder` and the builders' own tests. Write the command, its output and the date in `.specs/<board_id>/proofs.md`.
3. **The browser proof, once.** Only now, with no agent running, start the stack and run the feature's `*.e2e.ts` files as `## The browser proof` says. Record the command, its output, the duration and the date in `proofs.md`, and append the history line. When `## Proofs` has an `e2e` row and no `*.e2e.ts` file exists, or the run did not happen, the junction is red: the missing spec goes back to `qa-test-builder`.
4. **Indicators.** Run each command `plan.md` lists under `## Indicators` and record the value against the target. An indicator that needs the running stack is measured in the same window as the browser proof.
5. **Board.** Each check task of `tasks.md` goes to `in_progress` when the junction starts and to `in_review` when `proofs.md` records it green, in the `## Tasks` table; a red one goes to `blocked`. Then `board-sync`.
6. **A red test.** It becomes a `finding` claim. `claim-challenger` decides, from the contract and the evidence, whether the test or the code is wrong. A wrong test goes back to `qa-test-builder`; wrong code goes to the builder of its layer. An assertion is never weakened to make a test pass. Then the junction runs again, once.

## Gates

Dispatch in one message, read-only, on the same HEAD of `<board_id>`. Each gets the diff range, `plan.md`, the document, `proofs.md` and the manifest, and never another gate's findings.

| Gate | Agent | Runs when |
| --- | --- | --- |
| Architecture | `architect` in Gates mode, read-only: the flow, the placement and the public surface of `plan.md` kept, indicators against their targets, tradeoffs kept, every write inside its agent's paths | always |
| Code | `backend-review` or `frontend-review`, by the layers in the diff | always |
| Proofs | `factory-verifier`: each acceptance test fails when its rule is false; pass it `acceptance.md`, `plan.md`'s `## Proofs`, the acceptance tests and the path of `verification.md` | always |
| UI | `storybook-check` | the diff touches components or stories |
| UX | a `general-purpose` agent, read-only, with the brief and the `UX-*` rules of `references/ux-gate.md` | a user-facing flow changes |
| Security | a general-purpose agent with the `security-review` skill | always for `auth`, `rbac`, `tenancy`, `billing` and `data`; otherwise when the diff touches a route, a query or input handling |

A skipped gate is written in the run log with the reason. A reviewer does not reopen a tradeoff `plan.md` accepted; it may say the tradeoff no longer holds, with evidence.

Then every finding becomes a `finding` claim and goes to `claim-challenger`, which tries to show it is not real. Only findings that hold go to the fix: the agent that owns the path, in one pass. Round 2 is the junction again and the gates on what changed. A finding still open after round 2 goes to the person.

## Ship

The factory pushes and opens the pull request on its own (`FAC-09`). It ships only a delivery that is done; whether the pull request is ready or a draft depends only on the review triggers.

**Done.** Every condition holds, or the delivery does not ship: the failed condition goes back to its stage, and what is still open after the second round of gates goes to the person.

| Condition | Checked by |
| --- | --- |
| Every gate ran, or was skipped with a recorded reason | the run log |
| No finding open | the gates' reports and `verification.md` |
| Tests, type check and lint green at HEAD, and the `factory-verifier` verdict is `pass` | `proofs.md` and `verification.md` |
| Every `e2e` row of `## Proofs` has a green `*.e2e.ts` run, or the person's waiver | `proofs.md` |

**Review triggers.** Any one makes the pull request a draft that asks for a human review, with the trigger and its evidence at the top of the body. The plan approved at stop 1 is the baseline: what it declares is not a trigger.

| Trigger | Fires when | Checked by |
| --- | --- | --- |
| Contract break | the diff changes an exported contract (`type App`, shared schemas, a domain's contract entry) beyond `plan.md`'s approved `## Contract`, or removes or renames an export a consumer outside the diff still uses | `git diff <range>` on the contract files of the manifest, and a search for each removed or renamed export's consumers |
| Feature change | the delivery differs from the approved contract: a row dropped, changed or added after stop 1 without the person's words, or an entry in `run.md`'s `## Changes after stop 1` | `contract.md` against `acceptance.md`, `proofs.md` and `## Changes after stop 1` |
| Version change | a package's `version`, an existing dependency's version, or the runtime or toolchain version (`engines`, `packageManager`, `.bun-version`, `.tool-versions`) changes beyond what `plan.md` declares | `git diff <range>` on the manifests and version files, and the lockfile |

**Points of attention.** Never triggers, always listed in the pull request body when present, so the reviewer sees them: a migration in the diff, the capability `auth`, `rbac`, `tenancy`, `billing` or `data`, more than 400 changed lines (proposed default; a repository may set its own), a new dependency, a browser-proof waiver, and the decisions taken by policy.

1. Write each condition, each trigger and each point of attention with its evidence to the run log.
2. Push the branch and open the pull request through `git-ship`, from the worktree, with the issue key: with no trigger, pass the verdict `approve` and no `--auto-approve`, so the pull request opens ready and is not merged by CI; with a trigger, pass no verdict, so it opens as a draft. The title is a Conventional Commits header that carries the issue key; the body links the issue.
3. Post one comment on the card, signed `**[tc96:delivery · Ship]**`, with the pull request, ready or draft and why, and the points of attention. `board-sync` moves the issue to `in_review`; its sub-issues are already there from the build and the junction.
4. Report and end the turn: stop 2 waits for the person's merge request. A draft waits for their review first; a change they ask for goes to the agent that owns the path, then the junction and the gates on what changed, and `git-ship` updates the pull request.

## Merge

1. Merge through `gh-cli` only when the person asks (`GH-05`), with the repository's merge method.
2. After the merge: each issue to `done` with its evidence (command, output, date, environment), through `board-sync`. The factory never sets `published`. Write the lessons of the run to the run log, then, from the repository root, run `bash <this skill>/scripts/cleanup.sh <board_id>`: it removes both worktrees and deletes the local `<board_id>-qa` once it is joined. A worktree with uncommitted changes stops the cleanup; report it. The run folder stays in `.specs/<board_id>/`.
