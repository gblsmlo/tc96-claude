# Merge

Read at step 6, only with `--auto-approve` or `--merge`.

## Auto-approve

- GitHub does not let the author approve their own PR.
- So `--auto-approve` turns on auto-merge: CI decides.
- Preconditions, else stop and name the one that failed:
  - `gh repo view --json autoMergeAllowed` is true.
  - The default branch requires status checks (protection or ruleset).
  - Without a required check, `--auto` merges at once: refuse.
  - Local checks passed; with a GitHub issue, the body has `Closes #<n>` or `Refs #<n>`, as `GH-12` says.
- Open the PR ready, then `gh pr merge <n> --auto --squash --delete-branch` (or repo method).
- Confirm with `gh pr view <n> --json autoMergeRequest`.
- Do not wait for CI. A red check keeps the PR open.

## Merge

- Only with `--merge`; without it the skill never merges.
- Preconditions, else stop and name the one that failed:
  - Local checks passed; the PR is not a draft.
  - `gh pr checks <n>` shows no failed or pending required check.
  - With a GitHub issue, the body has `Closes #<n>` or `Refs #<n>`, as `GH-12` says.
- `gh pr merge <n> --squash --delete-branch` (or the repo method).
- Never `--admin`: a branch protection that blocks the merge stops the skill.
- Confirm with `gh pr view <n> --json state`, then run [cleanup.md](cleanup.md).
