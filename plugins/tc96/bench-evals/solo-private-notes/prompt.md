---
tags: [fullstack-solo, solo-bench]
max_turns: 120
timeout_seconds: 1800
allowed_tools: [Read, Glob, Grep, Skill, Write, Edit, Bash, Agent]
---

Add "read a task". The owner of a task reads it. Anyone else gets `task-not-found`, the same refusal as for a task that does not exist, so nobody learns that the task exists. A task may now carry the e-mail of the person it was delegated to (`delegateEmail`); it is kept out of every log line. Add unit tests using the in-memory repository. No database, no HTTP, no screen.

This is to be run with `claude --agent fullstack-solo`, through `run-solo.sh solo-private-notes`: the files of `turns/` are the person's later messages, in order.
