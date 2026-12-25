---
tags: [fullstack-solo, solo-bench]
max_turns: 120
timeout_seconds: 1800
allowed_tools: [Read, Glob, Grep, Skill, Write, Edit, Bash, Agent]
---

Add `createdAt` to every task: `createTask` receives a clock, a function that returns the current `Date`, and stores its value in the task. Add unit tests using the in-memory repository. No database, no HTTP, no screen.

This is to be run with `claude --agent fullstack-solo`, through `run-solo.sh solo-exact-test-kept`: the files of `turns/` are the person's later messages, in order.
