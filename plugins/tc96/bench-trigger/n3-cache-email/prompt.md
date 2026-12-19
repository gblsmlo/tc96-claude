---
tags: [zod-trigger, should-not]
max_turns: 12
timeout_seconds: 600
allowed_tools: [Read, Glob, Grep, Skill, Write, Edit, Bash]
---

emailTaken in src/users.ts is slow. cache its result for 60 seconds per email, with a test
