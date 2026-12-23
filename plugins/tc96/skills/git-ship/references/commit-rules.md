# Commit rules

Read at step 2, with [conventional-commit-rules.md](conventional-commit-rules.md).

- Header: `type(scope): subject`, imperative, at most 72 characters.
- Scope always: the package, app or capability (`core`, `api`, `quotes`).
- One step per commit: the commits read as the story of the work.
- Order: foundation first (schema, contract), consumers last (api, client).
- Tests go in the commit of the code they prove.
- A tooling change (a lint rule, a formatter option, a version upgrade) is its own
  commit, apart from feature code (`TOOL-11`).
- No "wip", "fix" or "address review" commits: fold them into their step.
- With an issue, footer `Refs: #<n>` on every commit; a `Closes #<n>` goes in the PR (`GH-12`).
- Check with `check_message.py`, commit with `git commit -F <file>`.
- The `git-commit-check` hook denies secrets and bad messages: fix the cause.

`--for human`: a body of bullets, at most 80 characters each, saying why.

```
feat(quotes): approve a quote from its link

- Customers answered by email, so approvals were lost.

Refs: #42
```

`--for agent`: no prose, footers only (`Token: value`).

```
feat(quotes): approve a quote from its link

Refs: #42
Touches: packages/core/quotes, apps/api
Verified: bun run test
```

- `Verified:` only names a check that actually ran.
