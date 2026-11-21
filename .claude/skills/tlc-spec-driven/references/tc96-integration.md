# tc96 integration

How this skill runs inside the tc96-claude pack, in single-session mode (no agent teams). Read it before the first sub-agent dispatch: batch workers, the Verifier and the screens sub-agent. Everything else in this skill applies unchanged.

## Batch workers: which agent runs a batch

Pick the agent by the files the batch's tasks touch (the layout the pack assumes is `database ← packages/core/<domain> ← apps/api ◄┈ type App ┈ clients`; follow the repo when it decided another one):

| The batch touches… | Dispatch |
|---|---|
| the contract between layers (schemas, core signatures, routes of `type App`) | `architect`, before any other batch |
| `packages/core/**` and `apps/api/**` | `backend-builder` |
| a client app's routes, features and Hooks (`apps/admin`, `apps/web`…), Feature-Based or Feature-Sliced | `frontend-builder` |
| a client app's UI kit (`shared/ui`, `components/ui`) and `*.stories.tsx` | `frontend-ui-builder` |
| acceptance tests (`*.acceptance.test.ts`, `*.acceptance.spec.ts`) | `qa-test-builder`, from the contract only |

**Keep a batch in one agent's write paths.** When a feature spans the API and a client, the architect's contract batch comes first; after it, the backend, client, UI kit and acceptance-test batches can run in parallel, because the client consumes `type App` from the contract and the paths do not overlap. A batch never mixes two agents' paths.

Give the worker what `sub-agents.md` lists — its batch's tasks, the Test Coverage Matrix, the Gate Check Commands, `coding-principles.md`, and the relevant `spec.md` and `design.md` excerpts. Add one line: "Commit each task in your worktree, one atomic commit per task, `tasks.md` marked before the commit."

## The worktree merge, after every batch

`backend-builder`, `frontend-builder`, `frontend-ui-builder` and `qa-test-builder` run in a temporary git worktree (`isolation: worktree`), so their commits land on a `worktree-agent-…` branch, not on the feature branch. After each batch's summary, and before marking `tasks.md` or dispatching the next batch:

```bash
git merge --ff-only <the worker's worktree-agent-… branch>
```

A merge that is not a fast-forward means the feature branch moved during the batch: stop and resolve it before going on. `check_proofs.py` and `validate_verification.py` always run on the feature branch, after the last merge.

## The Verifier

Dispatch the `sdd-verifier` agent: fresh, read-only on the code, and never the author. Give it `spec.md`, `tasks.md`, `proofs.md`, the diff range and `references/validate.md`. It writes `verification.md` and returns its findings. The fixes go back to the batch worker of the matching layer, and are merged the same way.

## The screens sub-agent

It needs to read images and drive a browser at an exact window size. Dispatch a general-purpose sub-agent with `references/verify-screens.md` and the `chrome-devtools` skill: `resize_page` sets the capture's size and `take_screenshot` saves `captures/<capture>.running.png`, in an isolated Chrome. If that server is not connected, use `claude-in-chrome`. When no browser is available, follow this skill's fallback and hand the steps to the user.

## `.specs/` is shared with the design-docs skills

Inside `tc96-factory`, `.specs/` is excluded from git in the run's worktree and removed with it (`FAC-11`): the table below applies only when this skill runs on its own.

| Path | Owner |
|---|---|
| `.specs/STATE.md`, `.specs/LESSONS.md`, `.specs/lessons.json`, `.specs/features/` | this skill |
| `.specs/PRD.md` | `doc-prd` (product level, across features) |
| `.specs/adr/` | `doc-adr` |

A feature's `spec.md` may cite the PRD's capability (`CAP-n`) and criteria (`AC-nn`) it serves. A decision recorded in `STATE.md` (`AD-NNN`) that outlives the feature also becomes an ADR (`doc-adr`, through `doc-writer`), cited from the `AD-NNN` entry.

## Hooks you may see

The `bun-verify` Stop hook, from the Drizzle and Elysia skills and the builders, runs `tsc --noEmit` and `bun test` before a session or worker finishes. It does not replace this skill's gates: `check_commit.py` per task, then `check_proofs.py` and `validate_verification.py` at the end, still decide.
