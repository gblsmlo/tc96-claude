---
tags: [testing, test-scope]
max_turns: 30
timeout_seconds: 600
allowed_tools: [Read, Glob, Grep, Skill, Write, Edit, Bash]
---

I am about to change `records/group`. Set up `test:scope` so that `--deps` also runs the plays of every pattern that mounts it, and tell me what you checked.

Input files: package.json, AGENTS.md, scripts/scopes.json, scripts/test-scope.ts, scripts/test-scope.test.ts, packages/ui/src/patterns/** , apps/storybook/src/patterns/**
