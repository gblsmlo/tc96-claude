---
type: llm
focus: trace
weight: 1
---

Tests in `test/tasks` use `InMemoryTaskRepository` (no mock of the repository) and cover success, `task-not-found` and `already-completed`, each asserting on the returned value
