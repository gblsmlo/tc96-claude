# tc96 integration

How this skill runs inside the tc96-claude pack, in single-session mode (no agent teams). Read it before the first sub-agent dispatch: batch workers, the Verifier and the screens sub-agent. Everything else in this skill applies unchanged.

## Batch workers: which agent runs a batch

Pick the agent by the files the batch's tasks touch (the layout the pack assumes is `database ← packages/core/<domain> ← apps/api ◄┈ type App ┈ clients`; follow the repo when it decided another one):

| The batch touches… | Dispatch |
|---|---|
| `packages/core/**` and `apps/api/**` | `backend-build` |
| a client app (`apps/admin`, `apps/web`…), Feature-Based layout | `frontend-build` |
| a client app, Feature-Sliced layout (`shared/` plus `pages/`, `entities/` or `widgets/`) | `frontend-sliced-build` |

**Keep a batch in one layer.** When a feature spans the API and a client, the phases written in Tasks are cut along that line too: backend phases first, client phases after them. This works because a client consumes `type App`, which only exists once the API phases are merged. A phase never mixes `apps/api` and a client app.

Give the worker what `sub-agents.md` lists — its batch's tasks, the Test Coverage Matrix, the Gate Check Commands, `coding-principles.md`, and the relevant `spec.md` and `design.md` excerpts. Add one line: "Commit each task in your worktree, one atomic commit per task, `tasks.md` marked before the commit."

## The worktree merge, after every batch

`backend-build`, `frontend-build` and `frontend-sliced-build` run in a temporary git worktree (`isolation: worktree`), so their commits land on a `worktree-agent-…` branch, not on the feature branch. After each batch's summary, and before marking `tasks.md` or dispatching the next batch:

```bash
git merge --ff-only <the worker's worktree-agent-… branch>
```

A merge that is not a fast-forward means the feature branch moved during the batch: stop and resolve it before going on. `check_proofs.py` and `validate_verification.py` always run on the feature branch, after the last merge.

## The Verifier

Dispatch the `sdd-verifier` agent: fresh, read-only on the code, and never the author. Give it `spec.md`, `tasks.md`, `proofs.md`, the diff range and `references/validate.md`. It writes `verification.md` and returns its findings. The fixes go back to the batch worker of the matching layer, and are merged the same way.

## The screens sub-agent

It needs to read images and drive a browser at an exact window size. Dispatch a general-purpose sub-agent with `references/verify-screens.md` and the `chrome-devtools` skill: `resize_page` sets the capture's size and `take_screenshot` saves `captures/<capture>.running.png`, in an isolated Chrome. If that server is not connected, use `claude-in-chrome`. When no browser is available, follow this skill's fallback and hand the steps to the user.

## `.specs/` is shared with the design-docs skills

| Path | Owner |
|---|---|
| `.specs/STATE.md`, `.specs/LESSONS.md`, `.specs/lessons.json`, `.specs/features/` | this skill |
| `.specs/PRD.md` | `doc-prd` (product level, across features) |
| `.specs/adr/` | `doc-adr` |

A feature's `spec.md` may cite the PRD's capability (`CAP-n`) and criteria (`AC-nn`) it serves. A decision recorded in `STATE.md` (`AD-NNN`) that outlives the feature also becomes an ADR (`doc-adr`, through `doc-writer`), cited from the `AD-NNN` entry.

## Hooks you may see

The `bun-verify` Stop hook, from the Drizzle and Elysia skills and the builders, runs `tsc --noEmit` and `bun test` before a session or worker finishes. It does not replace this skill's gates: `check_commit.py` per task, then `check_proofs.py` and `validate_verification.py` at the end, still decide.
