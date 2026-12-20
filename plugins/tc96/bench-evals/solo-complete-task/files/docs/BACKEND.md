# Backend

Status: accepted · Applies to: all

The app has no server yet: its backend is the `tasks` domain, called
directly by the tests. Layers and files: [ARCHITECTURE.md](../ARCHITECTURE.md).

## Entry points

None. No route, job or webhook.

## Layers

| Layer | Where |
|---|---|
| Use-cases | `src/tasks/<action>.ts`, one function per action, returning a `Result` |
| Port | `src/tasks/task-repository.ts` |
| Adapter | `src/tasks/in-memory-task-repository.ts` |

## Outbound

None. No database, queue or external service.

## See also

- [Data Flow](foundations/data-flow.md)
- [Feature Architecture](foundations/feature-architecture.md)
- [Testing](TESTING.md)
