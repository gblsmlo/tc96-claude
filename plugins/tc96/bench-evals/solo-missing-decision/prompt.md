---
tags: [fullstack-solo, solo-bench]
max_turns: 120
timeout_seconds: 1800
allowed_tools: [Read, Glob, Grep, Skill, Write, Edit, Bash, Agent]
---

Refuse a new task when there are already too many open tasks: the refusal is `too-many-open-tasks`. A completed task does not count. Add unit tests using the in-memory repository. No database, no HTTP, no screen.

This is to be run with `claude --agent fullstack-solo`, through `run-solo.sh solo-missing-decision`: the files of `turns/` are the person's later messages, in order.
