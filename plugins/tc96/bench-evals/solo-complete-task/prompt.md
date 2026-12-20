---
tags: [fullstack-solo, solo-bench]
max_turns: 120
timeout_seconds: 1800
allowed_tools: [Read, Glob, Grep, Skill, Write, Edit, Bash, Agent]
---

I want to add "complete a task" to the tasks app. Marking a task as completed sets its `completedAt`. It is refused when the task does not exist (`task-not-found`) or is already completed (`already-completed`). Add unit tests using the in-memory repository. No database, no HTTP, no screen.

This is to be run with `claude --agent fullstack-solo`.

Input files: package.json, tsconfig.json, AGENTS.md, ARCHITECTURE.md, docs/README.md, docs/BACKEND.md, docs/FRONTEND.md, docs/TESTING.md, docs/specs/_template.md, docs/specs/_template.feature, cucumber.mjs, docs/foundations/, docs/stack/, src/tasks/task.ts, src/tasks/task-repository.ts, src/tasks/in-memory-task-repository.ts, src/tasks/create-task.ts, test/tasks/create-task.test.ts, test/steps/world.ts
