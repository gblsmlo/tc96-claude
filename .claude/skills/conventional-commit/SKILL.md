---
name: conventional-commit
description: Use when staged or pending changes need a commit message, or a commit — "commit this", "write the commit message", "make a conventional commit", "is this message right", "split this into commits", "how do I mark a breaking change". Reads the diff and the repository's own convention (recent log, commitlint config), picks the type, scope and imperative description, adds a body that says why and footers for breaking changes and issue references, validates the message with an executable checker, and commits with `git commit -F` only when asked. Returns the message, the checker output and the commit hash. Never pushes. Not for rewriting published history, or the per-task commits of the tlc-spec-driven flow (that flow's check_commit.py decides).
source: "[Conventional Commits 1.0.0](https://www.conventionalcommits.org/en/v1.0.0/)"
tags:
  - skill
  - git
hooks:
  PreToolUse:
    - matcher: "Bash"
      hooks:
        - type: command
          if: "Bash(git *commit*)"
          command: 'bash -c ''for d in "${CLAUDE_SKILL_DIR:-/nonexistent}/scripts" "$CLAUDE_PROJECT_DIR/.claude/skills/conventional-commit/scripts" "$HOME/.claude/skills/conventional-commit/scripts" "${CLAUDE_PLUGIN_ROOT:-/nonexistent}/skills/conventional-commit/scripts"; do [ -f "$d/git-commit-check.py" ] && exec python3 -I "$d/git-commit-check.py"; done; exit 0'''
          timeout: 30
          onFailure: block
---

# conventional-commit

> **Source:** the [Conventional Commits 1.0.0](https://www.conventionalcommits.org/en/v1.0.0/) specification. `CC-*` IDs below are this skill's; the numbers in parentheses are the specification's items.
> Adapted from `github/awesome-copilot` (`skills/conventional-commit`, MIT). Origin and changes: `${CLAUDE_SKILL_DIR}/../../docs/conventional-commit/README.md`.

## The format

```
<type>[(<scope>)][!]: <description>

[body]

[footer(s)]
```

## Rules

| ID | Rule |
|---|---|
| `CC-01` | The header is `type`, an optional `(scope)`, an optional `!`, then `: ` and the description (spec 1, 4, 5). |
| `CC-02` | `feat` for a new capability, `fix` for a bug fix (spec 2, 3). The other types follow the table below or the repository's own list. |
| `CC-03` | The scope is a noun naming the part of the codebase, in parentheses: `feat(api):`, `fix(core/users):` (spec 4). |
| `CC-04` | The description is imperative, lowercase, with no final period: "add", not "added" or "adds". |
| `CC-05` | The header fits in 72 characters. |
| `CC-06` | A body starts after one blank line and says **why**, and what the diff alone does not show. Wrap it at 72 (spec 6, 7). |
| `CC-07` | Footers start after one blank line, one per line: `Token: value` or `Token #value`, with `-` in place of spaces (`Reviewed-by`, `Refs`) (spec 8, 9). |
| `CC-08` | A breaking change takes a `!` before the `:`, and/or a `BREAKING CHANGE:` footer, in uppercase, that says what breaks and how to migrate (spec 10–13, 15, 16). |
| `CC-09` | One logical change per commit. A diff that mixes a feature, a fix and formatting becomes several commits. |
| `CC-10` | **The repository's convention wins.** Its commitlint config, CONTRIBUTING, or the pattern of its recent log decide types, scopes, case and length. |

### Which type

| The change… | Type |
|---|---|
| adds a capability a user or a caller can use (a screen, a route, an option) | `feat` |
| corrects behavior that was wrong | `fix` |
| makes it faster, without changing behavior | `perf` |
| restructures code, with no change in behavior | `refactor` |
| only adds or fixes tests | `test` |
| only changes documentation | `docs` |
| only changes formatting (whitespace, quotes, semicolons) | `style` |
| changes the build, dependencies or the lockfile | `build` |
| changes the CI configuration | `ci` |
| undoes an earlier commit (add a `Refs: <sha>` footer) | `revert` |
| is other maintenance that does not fit above | `chore` |

**What counts as breaking:** a removed or renamed route, field or export; a status code or error body a client depends on; a required environment variable; a raised minimum runtime version. In this monorepo layout (`database ← packages/core/<domain> ← apps/api ◄┈ type App ┈ clients`), a change in `type App` that a client must adapt to is breaking.

## Workflow

1. **Read what changed.**
   - `git status --short`;
   - `git diff --cached` for what is staged;
   - `git diff` for what is not.

   When nothing is staged, propose the files that belong to this change. Stage them by name, never with `git add -A` or `git add .`. Never stage `.env*`, keys or credentials.
2. **Read the convention** (`CC-10`):
   - `git log --oneline -15`;
   - a `commitlint.config.*`, `.commitlintrc*`, or a `commitlint` key in `package.json`;
   - `CONTRIBUTING.md`.

   Note the types and scopes already in use, and follow them.
3. **One change or several?** (`CC-09`) When the diff mixes intents, say so and propose the split, with the files and the header of each commit. Commit them in order only when the person agrees.
4. **Write the message.** Pick the type from the table, the scope from the log or the package touched, and the description in imperative mood. Add a body when the why is not obvious from the header. Add footers for breaking changes (`CC-08`) and for issues (`Refs: #123`, `Closes #123`).
5. **Check it** with the checker below. Fix every `ERROR`. A `WARN` either gets fixed or stays for a stated reason.
6. **Commit, only when the person asked for a commit.**
   - Write the message to a file in the scratchpad or `$TMPDIR`, and run `git commit -F <file>`.
   - `-F` keeps the body and the footers intact. It also keeps a message that cites a denied flag (such as a snapshot-update option) from being blocked by a deny rule that matches the whole command line.
   - Then confirm with `git log -1 --format='%h %s'`.
   - Never `--no-verify`: a failing commit hook is a finding to report.
   - The skill's `git-commit-check` hook runs before the commit. It denies it when the change adds something that looks like a secret, or when the message fails `check_message.py`.
     - **Secret:** take it out, or unstage the file. Add a `gitleaks:allow` comment only when the person confirms it is not a secret.
     - **Message:** fix the file and commit again. Never look for another way to get the same commit through.
   - Never `--amend` a commit that was already pushed.
   - Never push from this skill. Pushing belongs to the person, or to the `git-ship` skill within its limits.

### Version and changelog

`scripts/release_notes.py` reads the Conventional Commits since the last `v*` tag:

```bash
python3 -I "${CLAUDE_SKILL_DIR}/scripts/release_notes.py" --print-version     # 1.4.0
python3 -I "${CLAUDE_SKILL_DIR}/scripts/release_notes.py" --write CHANGELOG.md
python3 -I "${CLAUDE_SKILL_DIR}/scripts/release_notes.py" --notes > "$TMPDIR/notes.md"
```

**How it picks the version:**
- a breaking change bumps the major (the minor while the version is `0.x`);
- `feat` bumps the minor;
- `fix`, `perf` and `revert` bump the patch;
- only `docs`, `chore`, `ci` and the like: it exits with 3 and writes nothing.

**What `CHANGELOG.md` gets** (Keep a Changelog):
- a section for the version, with "BREAKING CHANGES", "Added", "Fixed", "Changed" and "Reverted";
- "Other" for commits that are not Conventional Commits;
- a compare link.

### The checker

```bash
python3 -I "${CLAUDE_SKILL_DIR}/scripts/check_message.py" --file <message-file>
python3 -I "${CLAUDE_SKILL_DIR}/scripts/check_message.py" --message "feat(api): add user deletion"
python3 -I "${CLAUDE_SKILL_DIR}/scripts/check_message.py" --types feat,fix,chore --file <file>   # the repository's own list
```

It checks:
- the header shape and the type;
- the description's mood, case and final period;
- the header length;
- the blank lines;
- the footer tokens;
- the `BREAKING CHANGE` case;
- a `!` with no footer saying what breaks.

It prints `ERROR` and `WARN` lines and exits with 1 on any `ERROR`. Mood is a heuristic over common past and gerund forms: it catches "added" and "fixing", not every wrong verb.

## Examples

```
feat(api): add DELETE /users/:id
```

```
fix(admin): show the API error when the email is already taken

The form swallowed the 409 and stayed silent, so a duplicate looked
like a successful save.

Closes #42
```

```
feat(core/users)!: return createdAt as an ISO string

BREAKING CHANGE: `createdAt` in `type App` is now a string, not a Date.
Clients that call date methods on it must parse it first.
```

```
revert: feat(api): add DELETE /users/:id

Refs: 676104e
```

**Wrong → right:**
- `Added user deletion.` → `feat(api): add user deletion` (no type, past tense, final period);
- `feat!: send email (BREAKING CHANGE: email service required)` → `feat!: send email on registration`, with `BREAKING CHANGE: requires the email service` as a footer (the explanation belongs in the footer, not the header).

## Delivery block

End with it, every line filled. A line you cannot fill says why; it is never dropped.

```
Message:     <the header, and "+ body" / "+ N footers" when present>
Files:       <the files in the commit, or "not committed: message only">
Check:       <the checker's last line, plus any WARN kept and why>
Commit:      <short hash from git log -1, or "not committed: <reason>">
Not done:    push (left to the person); <anything else>
```
