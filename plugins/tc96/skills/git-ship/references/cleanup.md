# Cleanup

Runs without asking, on the default branch, when the PR is merged: right
after a merge, or when the PR is already merged at preflight.

- Proof first: `gh pr view <n> --json state,headRefOid` says `MERGED` and
  `headRefOid` equals `git rev-parse <branch>`. Otherwise stop and say why:
  the branch has commits that were never pushed.
- Branch in a worktree: `git worktree list` finds it; with `git status --short`
  empty there, `git worktree remove <path>`. With uncommitted or unpushed
  work, keep it and report it.
- Then `git switch <default>`, `git pull --ff-only origin <default>`, and
  `git branch -D <branch>`: a squash merge never marks the branch as merged,
  so `-d` fails.
- Only the `<type>/<slug>` branch this skill pushed. Never the default branch or a long-lived one.
- The remote branch goes with `--delete-branch` on the merge, or with the
  repository's "delete head branches" setting. Never `git push --delete`.
- Temporary files are not part of this step.
