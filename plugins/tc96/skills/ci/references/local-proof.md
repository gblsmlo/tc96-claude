---
description: "The order to prove a pipeline before pushing: runner tests, job scripts, actionlint, zizmor, act, clean-up, and what to report when act cannot run."
---

# Prove the pipeline before pushing (CI-38 … CI-40)

Run in order; stop at the first failure and fix it before the next step. Report each step with its command, time,
counts and exit code.

## 1. Runner and job scripts

```bash
bun test <tooling package>                         # plan, review and CLI tests
bun run ci:plan --base origin/main                 # the plan of the current change, as JSON
bun run ci:plan --base origin/main --draft true    # must be ["static"]
bun run ci:static                                   # each ci:<job> once (CI-13)
bun run ci:local --base origin/main                # optional: every planned job; skips jobs without a ci:<job> script
```

`ci:local` may run the whole suite when the change touches a root file; check the plan first and ask before a full
run.

## 2. Static analysis of the workflows

```bash
brew install actionlint zizmor act                 # once (macOS)
actionlint
zizmor --min-severity medium .github
```

## 3. act

```bash
df -h /                                            # need several GB free on the host
export DOCKER_HOST=$(docker context inspect <context> -f '{{.Endpoints.docker.Host}}')   # when Docker runs in a named context
docker run --rm alpine true                        # the engine can start a container

# a plain clone, never a git worktree (CI-39)
git clone -q --no-checkout <repo path> "$TMP/clone" && cd "$TMP/clone"
git remote set-url origin https://github.com/<owner>/<repo>.git
git fetch -q <repo path> refs/remotes/origin/main:refs/remotes/origin/main
git checkout -q -b ci/sandbox origin/main
# copy the changed and new files from the working tree, then commit them in the clone

act pull_request -W .github/workflows/ci.yml -e .github/ci/events/pr-draft.json \
  -P ubuntu-latest=catthehacker/ubuntu:act-latest --pull=false
act pull_request -W .github/workflows/agent-review.yml -e .github/ci/events/pr-labeled-review-code.json \
  -P ubuntu-latest=catthehacker/ubuntu:act-latest --pull=false
```

- `-n` does not evaluate `if:` that read the `plan` job's outputs; run without it.
- The draft event proves `plan → static → ci-ok` cheaply; the labeled events prove the routing (`run`, `reason`) with
  the paid step skipped by `ACT=true`.
- A service-container job (database) runs under `act` too, but costs more memory; skip it on a small Docker VM.

## 4. Clean up

```bash
docker ps -a --filter name=act- --format '{{.Names}}' | xargs -r docker rm -f
rm -rf "$TMP/clone"
```

## When act cannot run

"Read-only file system" from the daemon, an engine with no memory, or no Docker at all: name the unproven jobs in the
PR body and let the pull request's CI be their first run (CI-40). Never restart a shared Docker engine without asking:
other worktrees and the local database may run on it.
