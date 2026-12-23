# Docs index

Start here. Find the project's column, then the row of what you are about to
decide: the cell is the doc that governs it.

## Project profile

<!-- Fill in once. It tells which column applies. -->

| Question | Answer |
|---|---|
| Single app, or monorepo with workspaces? | ... |
| Code grouped by feature or capability? | ... |
| Does a client app act as a BFF in front of the API? | ... |

## Decision matrix

Paths are relative to `docs/` unless they start with `/`. A dash means the
decision does not exist in that architecture. The foundations in force and
their versions: `foundations/README.md`.

| Deciding… | Single app | Monorepo, feature-based | Monorepo + BFF |
|---|---|---|---|
| layers, direction, boundaries | `/ARCHITECTURE.md` | `/ARCHITECTURE.md` | `/ARCHITECTURE.md` |
| what a rule means, and why | `foundations/` | `foundations/` | `foundations/` |
| what a word means | `foundations/glossary.md` | `foundations/glossary.md` | `foundations/glossary.md` |
| how a tool applies a rule | `stack/` | `stack/` | `stack/` |
| versions of the runtime, tools and libraries; compiler options | `REQUIREMENTS.md` | `REQUIREMENTS.md` | `REQUIREMENTS.md` |
| apps, packages and folders | — | `STRUCTURE.md` | `STRUCTURE.md` |
| which capability owns a change | — | `capabilities/README.md` | `capabilities/README.md` |
| what one capability owns, exports and reaches | — | `capabilities/<c>.md` | `capabilities/<c>.md` |
| what a feature must do, and its proof | `specs/<feature>.md` | `specs/<c>/<feature>.md` | `specs/<c>/<feature>.md` |
| where frontend code goes | `FRONTEND.md` | `FRONTEND.md` | `FRONTEND.md` |
| where backend code goes | `BACKEND.md` | `STRUCTURE.md` | `STRUCTURE.md` |
| how data flows, the contract, optimistic writes | `foundations/data-flow.md` | `foundations/data-flow.md`, `foundations/data-flow-monorepo.md` | `foundations/data-flow.md`, `foundations/data-flow-monorepo.md`, `foundations/data-flow-bff.md` |
| where a schema lives and what derives from it | `foundations/schema-first.md` | `foundations/schema-first.md` | `foundations/schema-first.md` |
| where server-side data lives, migrations, retention | `DATA.md` | `DATA.md` | `DATA.md` |
| where a piece of client state is kept | `STORAGE.md` | `STORAGE.md` | `STORAGE.md` |
| the level of a test and where it lives | `TESTING.md` | `TESTING.md` | `TESTING.md` |
| which stories a component has | `STORYBOOK.md` | `STORYBOOK.md` | `STORYBOOK.md` |
| a security control | `SECURITY.md` | `SECURITY.md` | `SECURITY.md` |
| a reliability practice | `RELIABILITY.md` | `RELIABILITY.md` | `RELIABILITY.md` |
| environments, config, deploy, rollback, flags | `OPERATIONS.md` | `OPERATIONS.md` | `OPERATIONS.md` |
| the accessibility target | `foundations/accessibility.md` | `foundations/accessibility.md` | `foundations/accessibility.md` |
| a performance budget | `OPERATIONS.md`, `foundations/performance.md` | `OPERATIONS.md`, `foundations/performance.md` | `OPERATIONS.md`, `foundations/performance.md` |
| what proves the cause of a bug or a slowness | `foundations/evidence.md` | `foundations/evidence.md` | `foundations/evidence.md` |
| how healthy an area is | `QUALITY_SCORE.md` | `QUALITY_SCORE.md` | `QUALITY_SCORE.md` |
| how a doc, description or error message is written | `foundations/writing.md` | `foundations/writing.md` | `foundations/writing.md` |
| a choice that changes how the project is built | `decisions/` | `decisions/` | `decisions/` |

## Precedence, adding a doc, changing a foundation

[README.md](README.md), §§ 3–5.
