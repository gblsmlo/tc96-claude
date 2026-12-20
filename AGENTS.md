# tc96-claude

Single source of truth for the Claude Code harness used on every machine.

Read [`README.md`](README.md) before changing anything: it declares the
structure, where each change goes, the rules for every folder and the
commands.

Before writing or changing a doc, skill, agent, hook or MCP tool, read
[`docs/foundations/`](docs/foundations/README.md): where a rule is defined,
which layer wins a conflict (`KNOW-*`), and how it is written (`WRITE-*`).

## Rules

### Doc layers

Each doc is written in one place, its origin; every other place cites it or
holds a copy of it. Each layer gets what its reader uses, and nothing it
repeats.

- **Harness.** How the harness layers and writes knowledge (`KNOW-*`,
  `WRITE-*`), for whoever changes this repository.
  Path: `docs/foundations/`
- **Discipline origin.** The rules of a discipline and their reasons
  (architecture, data-flow, schema-first), for skills and agents on any
  machine.
  Path: `plugins/tc96/docs/<discipline>/`
- **Tool guide origin.** How one tool applies the disciplines (react,
  tanstack, zod, drizzle, elysia, bun, testing).
  Path: `plugins/tc96/docs/<tool>/`
- **Project foundation.** A copy of each discipline origin, plus the
  disciplines only projects have (testing, accessibility, performance,
  documentation).
  Path: `templates/base/docs/foundations/`
- **Project stack.** A copy of the tool guides the project uses.
  Path: `templates/base/docs/stack/`
- **Structure template.** The project's own choices (capabilities, apps,
  names) and an index of the rule IDs that points to its foundations.
  Path: `templates/single/`, `templates/monorepo/`, `templates/capability/`

### Barriers between the layers

- A discipline is written at its origin. Its copy in `templates/` changes in
  the same commit, and differs from the origin only by links and frontmatter
  (`KNOW-05`).
- A structure template cites rule IDs and section numbers; the rule text stays
  in the foundation (`KNOW-01`, `KNOW-07`).
- A procedure (order of decisions, self-check, finding format) belongs to a
  skill or agent, which cites the IDs it applies.
- A check a machine runs (lint, typecheck, `bin/validate.sh`) holds the
  enforcement; the tool guide says how to set it up (`KNOW-06`).
- Inside a created project, its copy wins over the plugin's (`KNOW-02`).
