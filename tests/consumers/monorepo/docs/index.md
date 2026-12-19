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
decision does not exist in that architecture. A tc96 discipline is linked
from `/ARCHITECTURE.md`, "Decisions in force".

| Deciding… | Single app | Monorepo, feature-based | Monorepo + BFF |
|---|---|---|---|
| layers, direction, boundaries | `/ARCHITECTURE.md` | `/ARCHITECTURE.md` | `/ARCHITECTURE.md` |
| apps, packages and folders | — | `MONOREPO.md` | `MONOREPO.md` |
| which capability owns a change | — | `capabilities/index.md` | `capabilities/index.md` |
| what one capability owns, exports and reaches | — | `capabilities/<c>.md` | `capabilities/<c>.md` |
| what a feature must do, and its proof | the `tc96:spec-planning` skill | `../specs/<c>/<feature>.md` | `../specs/<c>/<feature>.md` |
| where frontend code goes | `FRONTEND.md` | `FRONTEND.md` | `FRONTEND.md` |
| where backend code goes | `/ARCHITECTURE.md` | `MONOREPO.md` | `MONOREPO.md` |
| how data flows, the contract, optimistic writes | tc96 Data Flow | tc96 Data Flow, `monorepo.md` | tc96 Data Flow, `monorepo.md` and `bff.md` |
| where a schema lives and what derives from it | tc96 Schema First | tc96 Schema First | tc96 Schema First |
| where a piece of client state is kept | `STORAGE.md` | `STORAGE.md` | `STORAGE.md` |
| the level of a test and where it lives | `TESTING.md` | `TESTING.md` | `TESTING.md` |
| which stories a component has | `STORYBOOK.md` | `STORYBOOK.md` | `STORYBOOK.md` |
| a security control | `SECURITY.md` | `SECURITY.md` | `SECURITY.md` |
| a reliability practice | `RELIABILITY.md` | `RELIABILITY.md` | `RELIABILITY.md` |
| how healthy an area is | `QUALITY_SCORE.md` | `QUALITY_SCORE.md` | `QUALITY_SCORE.md` |

## Precedence

When two docs disagree, the more specific wins: a capability doc over a map,
a map over a guide. A tc96 discipline wins over the project's docs on what
it defines. Then fix the loser.

## Adding a doc

1. A map or a guide goes at the root of `docs/`; a capability as
   `capabilities/<c>.md`.
2. Start it with `Status:` and `Applies to:`. Status: draft, verified
   (matches the code) or outdated.
3. Add or change its row in the matrix above, in every column it applies to.
