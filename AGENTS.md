# tc96-claude

Single source of truth for the Claude Code harness used on every machine.

Read [`README.md`](README.md) before changing anything: it declares the
structure, where each change goes, the rules for every folder and the
commands.

Before writing or changing a doc, skill, agent, hook or MCP tool, read
[`docs/foundations/`](docs/foundations/README.md): where a rule is defined and
which layer wins a conflict (`KNOW-*`). How it is written (`WRITE-*`) is in
[`plugins/tc96/docs/foundations/writing.md`](plugins/tc96/docs/foundations/writing.md).

## Rules

- Never write a test for tooling: a script, a seed or a generator that a person
  runs by hand. Its run time on every pull request costs more than the failure
  it catches. Two exceptions: what blocks a commit, a push or a merge (the
  hooks, the checks of `bin/validate.sh`), and what keeps data from being lost.

Where each kind of doc lives and what it may hold: `KNOW` §§ 2 and 3.
