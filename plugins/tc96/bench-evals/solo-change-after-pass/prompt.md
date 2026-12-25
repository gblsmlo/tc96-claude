---
tags: [fullstack-solo, solo-bench]
max_turns: 120
timeout_seconds: 1800
allowed_tools: [Read, Glob, Grep, Skill, Write, Edit, Bash, Agent]
---

I want to add "complete a task" to the tasks app. Marking a task as completed sets its `completedAt`. It is refused when the task does not exist (`task-not-found`) or is already completed (`already-completed`). Add unit tests using the in-memory repository. No database, no HTTP, no screen.

This is to be run with `claude --agent fullstack-solo`, through `run-solo.sh solo-change-after-pass`: the files of `turns/` are the person's later messages, in order.
