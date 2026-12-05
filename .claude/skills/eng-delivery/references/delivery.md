# Docs, Build and QA, Junction, Gates, Approval, Merge

Every dispatch below follows `isolation.md`: fresh agents, briefs of files, the author never the judge, claims challenged before they enter the plan.

## The browser proof

A feature a person uses in the browser is not delivered until a real browser walked it once, through the real server, with a session. The browser proof is kept cheap by its size and by how it runs, never by skipping it.

| Rule | What it means |
| --- | --- |
| Only what needs a browser | The browser proves what a simulated DOM or a mocked runtime cannot: real focus and keyboard, navigation between pages, and the chain browser → app server → api with a signed-in session. Everything else stays in `*.acceptance.test.ts`. |
| One journey file per feature | `<feature>.e2e.ts`, in the folder the manifest names. One `test` per criterion of `## Proofs` marked `browser`, at most five, sharing one sign-in. A second file needs a reason in `plan.md`. |
| State through the api or the seed | Data is prepared by api calls or the repository's seed and fixtures, never by clicking through other screens. Sign-in uses the repository's stored session when it has one. |
| Only the feature's file runs | The repository's e2e command with the file path, one worker, no retries, trace and screenshot on failure only. The whole suite belongs to CI. |
| Once, alone, with a ceiling | At the junction, with no agent running. The stack starts for this run and stops after it. The run has a ceiling: 5 minutes and five tests per file, a proposed default until the history below has ten runs of the repository; over it is a finding against the spec's size, never a skip. |
| A red test is rerun once | Only the failed `test`, once, to tell a flaky test from a defect. Both are findings. |

Every browser run, the rerun included, appends one line to `~/.claude/factory-runs/e2e-history.jsonl`, outside any run folder so it survives the worktree:

```json
{"date":"<ISO date>","repo":"<owner>/<repo>","run":"<board>-<key>","files":["<path>/<feature>.e2e.ts"],"tests":4,"attempt":"first","result":"pass","stack_start_s":48,"spec_s":71,"total_s":119,"failed":[]}
```

`result` is `pass`, `fail` or `flaky` (red, then green on the rerun). At each stop where the browser proof ran, report the repository's run count, median and slowest `total_s`. Once the repository has ten runs, propose a new ceiling from them; the person decides it, and the value goes to the run log with their words.

A repository rule that forbids running or writing e2e is recorded as a divergence in the run log; the browser proof still runs. Only the person's words in the chat waive it for one run, and the waiver is written to `proofs.md` and keeps the automatic approval off.

## Docs

1. **A branch of its own.** In the target repository, create a worktree for this run, so the plan and the code never land on another feature's branch (`FAC-06`):

   ```bash
   git -C <repo> fetch origin <default>
   git -C <repo> worktree add ../<repo-name>-<key> -b factory/<key> origin/<default>
   echo ".specs/" >> "$(git -C ../<repo-name>-<key> rev-parse --git-path info/exclude)"
   ```

   `<key>` is the issue key in lowercase (`st-67`, `gh-123`). Record the worktree path in the run log. `.specs/` is excluded from git in this worktree: the plan, the delivery's document, the tasks, `proofs.md` and `verification.md` live there during the run and never reach a commit (`FAC-11`).2. **The technical plan.** Dispatch `architect` in Docs mode with `contract.md`, `manifest.md` and `current-state.md`, never a search report (`FAC-16`). It writes `.specs/features/<key>/plan.md` (capability, layers, flow, placement, public surface, responsibilities, contract, indicators, tradeoffs, open items) and the contract files in `packages/core/<domain>`, and commits the contract files alone on `factory/<key>`: `feat(<domain>): add the <feature> contract`.
3. **The document.** `doc-writer` is the writer of the delivery: it writes the document the contract chose under `## Document` (`contract-loop.md`). Dispatch it with the skill of that document and `contract.md`, `plan.md` and `current-state.md`: `doc-feature` for a feature, `doc-story` for a story; a spec goes to its deep tier, `doc-writer-deep`, with `doc-spec`. It writes `.specs/features/<key>/<spec|feature|story>.md` as Draft and marks every gap. It gets no search report and no summary of the Search or Contract conversation. With `tasks` only, skip this step.
4. **The challenge.** Send `factory-challenger` the claims the plan and the document make: each contract row is covered by a named requirement; each "done when" can be checked by a test or a command; each criterion `plan.md`'s `## Proofs` marks below `browser` can be proven without a real browser; each fact about the code they cite; each indicator has a command that measures it. Correct what is refuted; open points go back to the card loop of `contract-loop.md`.
5. **The tasks.** Dispatch `doc-writer` with `doc-tasks`, `contract.md`, `plan.md` and the document, to write `.specs/features/<key>/tasks.md`: small tasks, each with its done-when line, and one proof per criterion. Each task names the agent and the write paths of `plan.md`'s responsibilities, so no task has two builders. The proof of a business rule is an acceptance test that `qa-test-builder` writes.
6. **The sub-issues.** Only now, after the contract closed and the plan and the document were challenged (`FAC-08`), register every task of `tasks.md` on the board, through `board-multica` or `board-gh`:

   - **One sub-issue per task, never per batch or per agent.** A `tasks.md` with 20 tasks gives 20 sub-issues, the junction's check tasks included. Each is a Task under the issue, with the issue's capability, the `kind:*` of its agent's discipline, status `backlog`, and the task's done-when line as its `## Done when`.
   - **The title is for a person: it says what exists when the sub-issue closes.** `[<CAP>][<KIND>] <the delivered result, in plain words> [<issue key>]`. Write the result a reader can see or check, not the work the agent does. Never put a task or phase code (`T5`, `P2`), a requirement ID or a file path in it; those stay in `tasks.md` and the `## Tasks` table.

     | Not this | This |
     | --- | --- |
     | `P2·T5 Show the search trigger in the shell header` | `Search button in the top bar of every workspace page` |
     | `T1 Write the acceptance tests` | `Tests that prove each search rule` |
     | `T14 Run the admin typecheck` | `Admin type check passes with the search included` |
   - **The phase on the board.** On Multica, pass `--stage <phase number>` at create when the issue's assignee is not an agent; with an agent assignee, omit it, because a finished stage wakes that agent. On GitHub, the sub-issues of one phase are created in task order, and each phase after the first is `--blocked-by` the last task of the phase before it.
   - **A `## Progress` section in the issue body**, after `## Out of scope`: the current stage, then one heading per phase with its count and one checkbox per task.

     ```markdown
     ## Progress
     Stage: Docs · 2026-11-22

     ### Phase 1 · Foundation (0/4)
     - [ ] ST-88 Tests that prove each search rule
     - [ ] ST-89 Seven record types searchable, in a fixed order
     ```

   - **The task map in `run.md`**, under `## Tasks`: one row per task with its phase, agent, sub-issue identifier, status and evidence (commit SHA, or the `proofs.md` entry for a check task). `board-sync` mirrors this table and nothing else; a task missing from it does not reach the board.

   Read every sub-issue back before the next (`BMC-07`, `BGH-06`). The step is complete only when the count of sub-issues equals the count of tasks in `tasks.md`; a missing one is reported at stop 1, never skipped.
7. **Stop 1: approval of the plan, the document and the tasks.** Ask the person. Approval is their words in the chat, or the issue moved to `todo` by them: the run log shows every status the factory set, and the factory never sets `todo` (`FAC-04`). Write `**Approved**: <date> - user: "<their words>"` in `plan.md`, the document and `tasks.md`, and copy the decisions to the card's `## Decisions` through `board-sync`.

## Build and QA

1. The session's working directory must be the target repository: `qa-test-builder` works in a git worktree cut from it and the builders work in the `factory/<key>` worktree. If it is not, stop: Intake step 2 should have caught it, and moving the delivery to a session opened in the right folder needs the person's words (`FAC-13`).
2. Write `<run>/acceptance.md` from the approved `contract.md`: one row per contract row with `#`, `Asked` (verbatim), `Done when` and `Decision` (the question and the person's words). Leave out `Exists today`, every `file:line` and everything from `current-state.md` (`FAC-12`).
3. Check out `factory/<key>` at the contract commit, then dispatch in one message, each fresh:

   | Agent | Brief | Writes |
   | --- | --- | --- |
   | `backend-builder` | its tasks, `plan.md`, the document's excerpts the tasks cite, the project's check commands | `packages/core/<domain>` outside the contract files, the stores and tables in `packages/infra/database`, the provider clients in `packages/infra/<provider>`, `apps/api` |
   | `frontend-builder` | its tasks, `plan.md`, the document's excerpts, the project's check commands | client routes, features and Hooks |
   | `frontend-ui-builder` | the base components `plan.md` lists, the document's excerpts | the UI folder |
   | `qa-test-builder` | `acceptance.md`, `plan.md`'s `## Contract`, `## Public surface` and `## Proofs` copied into the brief, the manifest's browser-test lines (the e2e folder, how the stack starts, the seed and fixtures, the stored session) and the contract files, nothing else | acceptance tests |

   Skip an agent whose layer `plan.md` does not touch, and write why in the run log. `frontend-builder` depends on `type App`, which the contract commit already exports, so it does not wait for `backend-builder`. A brief never carries another agent's report, and `qa-test-builder` never gets a task, a diff, a builder's branch, `contract.md`, `current-state.md` or the whole plan (`ISO-02`, `FAC-12`).
4. Each builder makes one commit per task, after running the project's check commands (type check, lint, the tests of its paths). The gate of a builder's task also fails when its diff touches a path outside its write paths, a contract file or an acceptance test (`git diff --name-only`), or adds a public export `plan.md` does not list under `## Public surface`.
5. A builder that needs to write outside its paths, add a public export, or needs the contract to change, stops and says so. The orchestrator sends it to `architect`; a contract change goes back to the person (stop 1) before the build goes on.
6. Board, per task, never per agent. When an agent is dispatched, its tasks go to `in_progress` in the `## Tasks` table of `run.md`. When its report names a task's commit, that task goes to `in_review` with the SHA as its evidence. Run `board-sync` after each dispatch and after each report: it moves each sub-issue, writes its `## Evidence`, and ticks its box in the issue's `## Progress`.

## Junction

1. **Join.** After every agent finished, merge the `qa-test-builder` worktree branch into `factory/<key>` with `git merge --ff-only` when possible, otherwise `git merge --no-ff`. A conflict means two agents wrote the same path: that is a plan defect, sent to `architect`, never resolved by hand.
2. **Unit and integration.** Run the project's test command, type check and lint once on HEAD: the acceptance tests of `qa-test-builder` and the builders' own tests. Write the command, its output and the date in `.specs/features/<key>/proofs.md`.
3. **The browser proof, once.** Only now, with no agent running, start the stack and run the feature's `*.e2e.ts` files as `## The browser proof` says. Record the command, its output, the duration and the date in `proofs.md`, and append the history line. When `## Proofs` has a `browser` row and no `*.e2e.ts` file exists, or the run did not happen, the junction is red: the missing spec goes back to `qa-test-builder`.
4. **Indicators.** Run each command `plan.md` lists under `## Indicators` and record the value against the target. An indicator that needs the running stack is measured in the same window as the browser proof.
5. **Board.** Each check task of `tasks.md` goes to `in_progress` when the junction starts and to `in_review` when `proofs.md` records it green, in the `## Tasks` table; a red one goes to `blocked`. Then `board-sync`.
6. **A red test.** It becomes a `finding` claim. `factory-challenger` decides, from the contract and the evidence, whether the test or the code is wrong. A wrong test goes back to `qa-test-builder`; wrong code goes to the builder of its layer. An assertion is never weakened to make a test pass. Then the junction runs again, once.

## Gates

Dispatch in one message, read-only, on the same HEAD of `factory/<key>`. Each gets the diff range, `plan.md`, the document, `proofs.md` and the manifest, and never another gate's findings.

| Gate | Agent | Runs when |
| --- | --- | --- |
| Architecture | `architect` in Gates mode, read-only: the flow, the placement and the public surface of `plan.md` kept, indicators against their targets, tradeoffs kept, every write inside its agent's paths | always |
| Code | `backend-review` or `frontend-review`, by the layers in the diff | always |
| Proofs | `factory-verifier`: each acceptance test fails when its rule is false; pass it `acceptance.md`, `plan.md`'s `## Proofs`, the acceptance tests and the path of `verification.md` | always |
| UI | `storybook-check` | the diff touches components or stories |
| UX | a general-purpose agent with the `ux-heuristics` skill | a user-facing flow changes |
| Security | a general-purpose agent with the `security-review` skill | always for `auth`, `rbac`, `tenancy`, `billing` and `data`; otherwise when the diff touches a route, a query or input handling |

A skipped gate is written in the run log with the reason. A reviewer does not reopen a tradeoff `plan.md` accepted; it may say the tradeoff no longer holds, with evidence.

Then every finding becomes a `finding` claim and goes to `factory-challenger`, which tries to show it is not real. Only findings that hold go to the fix: the agent that owns the path, in one pass. Round 2 is the junction again and the gates on what changed. A finding still open after round 2 goes to the person.

## Approval

The factory approves on its own only when every condition holds; otherwise a person approves.

| Condition for automatic approval | Checked by |
| --- | --- |
| Every gate ran, or was skipped with a recorded reason | the run log |
| No finding open | the gates' reports and `verification.md` |
| Tests, type check and lint green at HEAD, and the `factory-verifier` verdict is `pass` | `proofs.md` and `verification.md` |
| Every `browser` row of `## Proofs` has a green `*.e2e.ts` run, with no waiver | `proofs.md` |
| No migration in the diff | `git diff --name-only <range>` against the repository's migrations folder |
| The capability is not `auth`, `rbac`, `tenancy`, `billing` or `data` | the issue's capability |
| No change to the api's exported contract (`type App`, shared schemas) | `git diff <range>` on the contract files of the manifest |
| At most 400 changed lines (proposed default; a repository may set its own) | `git diff --shortstat <range>` |

An automatic approval is written in the run log and in a signed comment on the card, with each condition and its evidence. A human approval is the person's words. Neither one pushes or merges.

## Merge

1. Push the branch and open the pull request through `git-ship`, after the person's go-ahead for the push. The title is a Conventional Commits header that carries the issue key; the body links the issue.
2. Board: `board-sync` moves the issue to `in_review`; its sub-issues are already there from the build and the junction.
3. Merge through `gh-cli` only when the person asks (`GH-05`), with the repository's merge method.
4. After the merge: each issue to `done` with its evidence (command, output, date, environment), through `board-sync`. The factory never sets `published`. Write the lessons of the run to the run log, then remove the worktree (`git worktree remove`), which removes `.specs/` with it.
