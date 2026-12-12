# Stage 4: Verifier

Every dispatch below follows `SKILL.md`, Working with agents: fresh agents, briefs of sources, the author never the judge.

## The browser proof

A feature a person uses in the browser is not delivered until a real browser walked it once, through the real server, with a session. The browser proof is kept cheap by its size and by how it runs, never by skipping it.

| Rule | What it means |
| --- | --- |
| Only what needs a browser | The browser proves what a simulated DOM or a mocked runtime cannot: real focus and keyboard, navigation between pages, and the chain browser → app server → api with a signed-in session. Everything else stays in `*.acceptance.test.ts`. |
| One journey file per feature | `<feature>.e2e.ts`, in the folder `plan.md`'s `## Context` names. One `test` per scenario of the test plan at level `e2e`, at most five, sharing one sign-in. A second file needs a reason in `## Design`. |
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

## Junction

1. **Join.** After every agent finished, from the repository root run `bash <this skill>/scripts/join.sh <board_id>`: it merges `<board_id>-qa`, the QA's branch, into `<board_id>`, fast-forward when possible, otherwise with a merge commit. Exit 3 is a conflict, already aborted, with the paths printed: two agents wrote the same path, a plan defect sent to `architect`, never resolved by hand.
2. **Unit and integration.** Run the project's test command, type check and lint once on HEAD: the acceptance tests of `qa-test-builder` and the builders' own tests. Write the command, its output and the date in `.specs/<board_id>/proofs.md`.
3. **The browser proof, once.** Only now, with no agent running, start the stack and run the feature's `*.e2e.ts` files as `## The browser proof` says. Record the command, its output, the duration and the date in `proofs.md`, and append the history line. When the test plan has an `e2e` scenario and no `*.e2e.ts` file exists, or the run did not happen, the junction is red: the missing spec goes back to `qa-test-builder`.
4. **Indicators.** Run each command `## Design` lists as an indicator and record the value against the target. An indicator that needs the running stack is measured in the same window as the browser proof.
5. **Board.** Each check task of `## Tasks` goes to `in_progress` when the junction starts and to `in_review` when `proofs.md` records it green, in `run.md`'s `## Tasks` table; a red one goes to `blocked`. Then `board-sync`.
6. **A red test.** It becomes a `finding` claim. `claim-challenger` decides, from the contract and the evidence, whether the test or the code is wrong. A wrong test goes back to `qa-test-builder`; wrong code goes to the builder of its layer. An assertion is never weakened to make a test pass. Then the junction runs again, once.

## Gates

Dispatch in one message, read-only, on the same HEAD of `<board_id>`. Each gets the diff range, `plan.md` and `proofs.md`, and never another gate's findings.

| Gate | Agent | Runs when |
| --- | --- | --- |
| Architecture | `architect` in Gates mode, read-only: the flow, the placement and the public surface of `## Design` kept, indicators against their targets, tradeoffs kept, every write inside its agent's paths | always |
| Code | `backend-review` or `frontend-review`, by the layers in the diff | always |
| Proofs | `factory-verifier`: each acceptance test fails when its rule is false, and for a bug the regression test fails at the commit the QA's worktree was cut from, before the fix; pass it `## Contract`, the test plan, the acceptance tests and the path of `verification.md`, whose `## Verifier` section it writes | always |
| UI | `storybook-check` | the diff touches components or stories |
| UX | a `general-purpose` agent, read-only, with the brief and the `UX-*` rules of `references/ux-gate.md` | a user-facing flow changes |
| Security | a general-purpose agent with the `security-review` skill | always for `auth`, `rbac`, `tenancy`, `billing` and `data`; otherwise when the diff touches a route, a query or input handling |

A skipped gate is written in the run log with the reason. A reviewer does not reopen a tradeoff `## Design` accepted; it may say the tradeoff no longer holds, with evidence.

Then every finding becomes a `finding` claim and goes to `claim-challenger`, which tries to show it is not real. Only findings that hold go to the fix: the agent that owns the path, in one pass. Round 2 is the junction again and the gates on what changed. A finding still open after round 2 goes to the person.

## Ship

The factory pushes and opens the pull request on its own (`FAC-09`). It ships only a delivery that is done; whether the pull request is ready or a draft depends only on the review triggers.

**Done.** Every condition holds, or the delivery does not ship: the failed condition goes back to its stage, and what is still open after the second round of gates goes to the person.

| Condition | Checked by |
| --- | --- |
| Every gate ran, or was skipped with a recorded reason | the run log |
| No finding open | the gates' reports and `verification.md`'s `## Verifier` |
| Tests, type check and lint green at HEAD, and the `factory-verifier` verdict is `pass` | `proofs.md` and `verification.md`'s `## Verifier` |
| Every `e2e` scenario of the test plan has a green `*.e2e.ts` run, or the person's waiver | `proofs.md` |

**Review triggers.** Any one makes the pull request a draft that asks for a human review, with the trigger and its evidence at the top of the body. The contract approved at stop 1 and the design written from it are the baseline: what they declare is not a trigger.

| Trigger | Fires when | Checked by |
| --- | --- | --- |
| Contract break | the diff changes an exported contract (`type App`, shared schemas, a domain's contract entry) beyond the code contract of `## Design`, or removes or renames an export a consumer outside the diff still uses | `git diff <range>` on the contract files `## Design` names, and a search for each removed or renamed export's consumers |
| Feature change | the delivery differs from the approved contract: a row dropped, changed or added after stop 1 without the person's words, or an entry in `run.md`'s `## Changes after stop 1` | `## Contract` against `proofs.md` and `## Changes after stop 1` |
| Version change | a package's `version`, an existing dependency's version, or the runtime or toolchain version (`engines`, `packageManager`, `.bun-version`, `.tool-versions`) changes beyond what `## Design` declares | `git diff <range>` on the manifests and version files, and the lockfile |

**Points of attention.** Never triggers, always listed in the pull request body when present, so the reviewer sees them: a migration in the diff, the capability `auth`, `rbac`, `tenancy`, `billing` or `data`, more than 400 changed lines (proposed default; a repository may set its own), a new dependency, a browser-proof waiver, and the decisions taken by policy.

1. Write each condition, each trigger and each point of attention with its evidence to the run log.
2. Push the branch and open the pull request through `git-ship`, from the worktree, with the issue key: with no trigger, pass the verdict `approve` and no `--auto-approve`, so the pull request opens ready and is not merged by CI; with a trigger, pass no verdict, so it opens as a draft. The title is a Conventional Commits header that carries the issue key; the body links the issue.
3. Post one comment on the card, signed `**[tc96:delivery · Ship]**`, with the pull request, ready or draft and why, and the points of attention. `board-sync` moves the issue to `in_review`; its sub-issues are already there from the build and the junction.
4. Report and end the turn: stop 2 waits for the person's merge request. A draft waits for their review first; a change they ask for goes to the agent that owns the path, then the junction and the gates on what changed, and `git-ship` updates the pull request.

## Merge

1. Merge through `gh-cli` only when the person asks (`GH-05`), with the repository's merge method.
2. After the merge: each issue to `done` with its evidence (command, output, date, environment), through `board-sync`. The factory never sets `published`. Write the lessons of the run to the run log, then, from the repository root, run `bash <this skill>/scripts/cleanup.sh <board_id>`: it removes both worktrees and deletes the local `<board_id>-qa` once it is joined. A worktree with uncommitted changes stops the cleanup; report it. The run folder stays in `.specs/<board_id>/`.
