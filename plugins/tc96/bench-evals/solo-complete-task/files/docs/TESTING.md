# Testing

## Levels

- Unit: each use-case, against `InMemoryTaskRepository`. No mocks of the repository.

## Where

- `test/tasks/<use-case>.test.ts`, one file per use-case.

## Command

- Scoped: `bun test test/tasks`.
- Types: `bun run typecheck`.

Every refusal a use-case can return has its own test.
