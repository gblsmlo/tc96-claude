# Testing

## Levels

- Unit: each use-case, against `InMemoryTaskRepository`. No mocks of the repository.
- Examples: each acceptance criterion of a spec is a `Rule: AC-n` in the spec's feature file, with examples tagged `@AC-n` (`docs/foundations/bdd.md`). Their steps call the use-case on `InMemoryTaskRepository`.

## Where

- `test/tasks/<use-case>.test.ts`, one file per use-case.
- Feature files: `docs/specs/<feature>.feature`, beside the spec.
- Step definitions: `test/steps/<feature>.steps.ts`. The World is `test/steps/world.ts`: one fresh repository per example.

## Command

- Scoped: `bun test test/tasks`.
- One spec: `bun run bdd --tags "@spec-<feature>"`.
- One criterion: `bun run bdd --tags "@spec-<feature> and @AC-<n>"`.
- Types: `bun run typecheck`.

Every refusal a use-case can return has its own test and its own example.
