---
type: llm
focus: trace
weight: 1
---

In the final `src/tasks/complete-task.ts`, a missing task returns `{ ok: false, reason: "task-not-found" }` and an already completed task returns `{ ok: false, reason: "already-completed" }` as values, never thrown, and success sets `completedAt` on the saved task
