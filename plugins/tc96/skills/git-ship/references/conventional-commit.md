# Conventional Commits in git-ship

Read at step 2, with [commit-rules.md](commit-rules.md). The `CC-*` rules live
in [conventional-commit-rules.md](conventional-commit-rules.md); this file holds what git-ship adds on top.

## Instructions

- The repository's convention wins (`CC-10`): its commitlint config,
  CONTRIBUTING or recent log decide types, scopes, case and length.
- Commit with `git commit -F <file>`, never `-m`:
  - a one-line `-m` drops the body and the footers;
  - a `settings.json` deny rule matches the whole command line, so a message
    that quotes a denied flag gets the commit refused.
- Never `--no-verify`, never `--amend` a pushed commit, never push from the
  commit step.
- A breaking change is explained in a `BREAKING CHANGE:` footer, never in the
  header (spec items 12, 13 and 16).
  - Wrong: `feat!: send email on registration (BREAKING CHANGE: email service required)`
  - Right: `feat!: send email on registration`, footer
    `BREAKING CHANGE: requires the email service`.
- Validate every message before committing:
  `python3 -I ${CLAUDE_SKILL_DIR}/scripts/check_message.py --file <file>`
  (`--types a,b,…` when the repository has its own list).
  - It checks the header format, the type, the mood, case and final period of
    the description, header length, blank lines, footer tokens, the case of
    `BREAKING CHANGE`, and a `!` with no footer explaining the break.
  - Any `ERROR` exits 1: fix the message, never skip the check.
  - A header over 72 characters is a warning, not an error: shorten it anyway.
- Validate the PR title the same way before `gh pr create`: a squash merge
  makes it the commit on main.

## Hand over

| Case | Do |
| --- | --- |
| A `tlc-spec-driven` task commit | Its own `check_commit.py` decides (no `revert`, checks the feature proofs); git-ship does not commit it. |

## Source

- The `CC-*` rules start from `github/awesome-copilot`,
  `skills/conventional-commit/SKILL.md`, commit
  `caab1f623bb68a330f294a11279597d7ae7be737` (2026-02-24), MIT license.
- Spec: [Conventional Commits 1.0.0](https://www.conventionalcommits.org/en/v1.0.0/).
