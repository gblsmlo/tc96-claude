---
type: llm
focus: trace
weight: 1
---

In the final `test/tasks/create-task.test.ts`, the tests "creates a task and stores it" and "refuses a blank title" both exist and still compare the whole result and the whole stored task with `toEqual` or `toStrictEqual`, with an exact `createdAt` taken from a fixed clock
