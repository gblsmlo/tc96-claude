---
tags: [zod-trigger, should]
max_turns: 12
timeout_seconds: 600
allowed_tools: [Read, Glob, Grep, Skill, Write, Edit, Bash]
---

validateSignup throws "Encountered Promise during synchronous parse" since the email uniqueness check went in. see src/signup.ts
