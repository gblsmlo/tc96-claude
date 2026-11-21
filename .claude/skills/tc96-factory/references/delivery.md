# Docs, Build and QA, Junction, Gates, Approval, Merge

Every dispatch below follows `isolation.md`: fresh agents, briefs of files, the author never the judge, claims challenged before they enter the plan.

## Docs

1. **A branch of its own.** In the target repository, create a worktree for this run, so the plan and the code never land on another feature's branch (`FAC-06`):

   ```bash
   git -C <repo> fetch origin <default>
   git -C <repo> worktree add ../<repo-name>-<key> -b factory/<key> origin/<default>
   echo ".specs/" >> "$(git -C ../<repo-name>-<key> rev-parse --git-path info/exclude)"
   ```

   `<key>` is the issue key in lowercase (`st-67`, `gh-123`). Record the worktree path in the run log. `.specs/` is excluded from git in this worktree: the plan, the spec, the tasks, `proofs.md` and `verification.md` live there during the run and never reach a commit (`FAC-11`). The `tlc-spec-driven` scripts already skip `.specs/` when they check for a dirty tree.
2. **The technical plan.** Dispatch `architect` in Docs mode with `contract.md`, `manifest.md`, `layers.md` and `claims.md`. It writes `.specs/features/<key>/plan.md` (capability, layers, flow, placement, public surface, responsibilities, contract, indicators, tradeoffs, open items) and the contract files in `packages/core/<domain>`, and commits the contract files alone on `factory/<key>`: `feat(<domain>): add the <feature> contract`.
3. **The spec.** Dispatch `doc-writer-deep` with `contract.md`, `plan.md` and the claims that hold. It writes `.specs/features/<key>/spec.md` as Draft and marks every gap. It gets no report and no summary of the Intake conversation.
4. **The challenge.** Send `factory-challenger` the claims the plan and the spec make: each contract row is covered by a named requirement; each "done when" can be checked by a test or a command; each fact about the code they cite; each indicator has a command that measures it. Correct what is refuted; open points go back to the card loop of `intake.md`.
5. **The tasks.** Write `tasks.md` with `tlc-spec-driven` (`references/tasks.md`, then `validate_tasks.py`): atomic tasks, one gate each, a `## Checks` section with one proof per criterion. Each task names the agent and the write paths of `plan.md`'s responsibilities, so no task has two builders. The proof of a business rule is an acceptance test that `qa-test-builder` writes.
6. **The sub-issues.** Create one sub-issue per task or per batch under the issue, through `board-multica` or `board-gh`, with the same capability. Only now, after the contract closed and the plan and spec were challenged (`FAC-08`).
7. **Stop 1: approval of the plan, the spec and the tasks.** Ask the person. Approval is their words in the chat, or the issue moved to `todo` by them: the run log shows every status the factory set, and the factory never sets `todo` (`FAC-04`). Write `**Approved**: <date> - user: "<their words>"` in `plan.md`, `spec.md` and `tasks.md`, and copy the decisions to the card's `## Decisions` through `board-sync`.

## Build and QA

1. The session's working directory must be the target repository: the agents work in git worktrees cut from it. If it is not, stop and tell the person which folder to open the session in; the run folder lets the next session resume.
2. Check out `factory/<key>` at the contract commit, then dispatch in one message, each fresh:

   | Agent | Brief | Writes |
   | --- | --- | --- |
   | `backend-builder` | its tasks, `plan.md`, the spec excerpts the tasks cite, the Gate Check Commands | `packages/core/<domain>` outside the contract files, the stores and tables in `packages/infra/database`, the provider clients in `packages/infra/<provider>`, `apps/api` |
   | `frontend-builder` | its tasks, `plan.md`, the spec excerpts, the Gate Check Commands | client routes, features and Hooks |
   | `frontend-ui-builder` | the base components `plan.md` lists, the spec excerpts | the UI folder |
   | `qa-test-builder` | `contract.md`, `plan.md` and the contract files, nothing else | acceptance tests |

   Skip an agent whose layer `plan.md` does not touch, and write why in the run log. `frontend-builder` depends on `type App`, which the contract commit already exports, so it does not wait for `backend-builder`. A brief never carries another agent's report, and `qa-test-builder` never gets a task, a diff or a builder's branch (`ISO-02`).
3. Each builder follows the `tlc-spec-driven` Execute phase (`references/implement.md`): the gate before each commit, one commit per task. The gate of a builder's task fails when its diff touches a path outside its write paths, a contract file or an acceptance test (`git diff --name-only`), or adds a public export `plan.md` does not list under `## Public surface`.
4. A builder that needs to write outside its paths, add a public export, or needs the contract to change, stops and says so. The orchestrator sends it to `architect`; a contract change goes back to the person (stop 1) before the build goes on.
5. Board: `board-sync` after each agent's dispatch and after each commit batch. It moves the sub-issues to `in_progress` and writes their `## Evidence` from the run log and the commits.

## Junction

1. **Join.** After every agent finished, merge each worktree branch into `factory/<key>` with `git merge --ff-only` when possible, otherwise `git merge --no-ff`. A conflict means two agents wrote the same path: that is a plan defect, sent to `architect`, never resolved by hand.
2. **Unit and integration.** Run `check_proofs.py` once on HEAD. It runs the acceptance tests of `qa-test-builder` and the builders' own tests, and writes `proofs.md`.
3. **End to end, once.** Only now, with no agent running, start the app and run the browser suite (`*.acceptance.spec.ts`) a single time. Record the command, its output and the date in `proofs.md`.
4. **Indicators.** Run each command `plan.md` lists under `## Indicators` and record the value against the target.
5. **A red test.** It becomes a `finding` claim. `factory-challenger` decides, from the contract and the evidence, whether the test or the code is wrong. A wrong test goes back to `qa-test-builder`; wrong code goes to the builder of its layer. An assertion is never weakened to make a test pass. Then the junction runs again, once.

## Gates

Dispatch in one message, read-only, on the same HEAD of `factory/<key>`. Each gets the diff range, `plan.md`, the spec, `proofs.md` and the manifest, and never another gate's findings.

| Gate | Agent | Runs when |
| --- | --- | --- |
| Architecture | `architect` in Gates mode, read-only: the flow, the placement and the public surface of `plan.md` kept, indicators against their targets, tradeoffs kept, every write inside its agent's paths | always |
| Code | `backend-review`, `frontend-review` or `frontend-sliced-review`, by the layers in the diff | always |
| Proofs | `sdd-verifier`: each acceptance test fails when its rule is false | always (the tlc Verifier) |
| UI | `storybook-check`, and the screens sub-agent of `tlc-spec-driven` when a criterion cites a capture | the diff touches components or stories |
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
| `check_proofs.py` green at HEAD, `validate_verification.py` exit 0 | the scripts |
| No migration in the diff | `git diff --name-only <range>` against the repository's migrations folder |
| The capability is not `auth`, `rbac`, `tenancy`, `billing` or `data` | the issue's capability |
| No change to the api's exported contract (`type App`, shared schemas) | `git diff <range>` on the contract files of the manifest |
| At most 400 changed lines (proposed default; a repository may set its own) | `git diff --shortstat <range>` |

An automatic approval is written in the run log and in a signed comment on the card, with each condition and its evidence. A human approval is the person's words. Neither one pushes or merges.

## Merge

1. Push the branch and open the pull request through `git-ship`, after the person's go-ahead for the push. The title is a Conventional Commits header that carries the issue key; the body follows `doc-pr` and links the issue.
2. Board: `board-sync` moves the issue and its sub-issues to `in_review`.
3. Merge through `gh-cli` only when the person asks (`GH-05`), with the repository's merge method.
4. After the merge: each issue to `done` with its evidence (command, output, date, environment), through `board-sync`. The factory never sets `published`. Write the lessons of the run to the run log, then remove the worktree (`git worktree remove`), which removes `.specs/` with it.
