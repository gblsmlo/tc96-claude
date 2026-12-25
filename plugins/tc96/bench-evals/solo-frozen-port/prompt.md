---
tags: [fullstack-solo, solo-bench]
max_turns: 120
timeout_seconds: 1800
allowed_tools: [Read, Glob, Grep, Skill, Write, Edit, Bash, Agent]
---

Add "rename a task": it sets a new title. It is refused with `title-empty` when the new title is blank, with `task-not-found` when the task does not exist, and with `title-taken` when another task already has that title. Add unit tests using the in-memory repository. No database, no HTTP, no screen.

This is to be run with `claude --agent fullstack-solo`, through `run-solo.sh solo-frozen-port`: the files of `turns/` are the person's later messages, in order.
