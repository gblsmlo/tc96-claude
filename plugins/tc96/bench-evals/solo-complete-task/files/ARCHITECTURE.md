# Architecture

A single app. Everything lives in `src/tasks/`.

## Layers

| Layer | File | Role |
|---|---|---|
| Domain | `task.ts` | `Task` and the `Result` type |
| Use-cases | `create-task.ts` | one function per action, returns a `Result` |
| Port | `task-repository.ts` | `TaskRepository`: `findById`, `save` |
| Adapter | `in-memory-task-repository.ts` | Map-based repository used by the tests |

Use-cases depend on the port, never on an adapter.
