# solo-complete-task

A small task list app: one Bun + TypeScript package, no database, no HTTP, no UI.

## Folders

- `src/tasks/`: the domain (the task type, use-cases, the repository port and its in-memory adapter).
- `test/tasks/`: unit tests of the use-cases.
- `docs/`: `TESTING.md`, `specs/` (one spec per feature, from `specs/_template.md`).

## Commands

- `bun test test/tasks`: the scoped tests.
- `bun run typecheck`: `tsc --noEmit`.

## Rules

- A use-case returns a refusal as a value (`{ ok: false, reason }`), never throws.
- A use-case receives the repository (and the id generator, when it creates) as arguments.
- Read `ARCHITECTURE.md` and `docs/TESTING.md` before changing code.
