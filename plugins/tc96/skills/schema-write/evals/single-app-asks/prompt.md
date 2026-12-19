---
tags: [contract, ask]
max_turns: 20
timeout_seconds: 600
allowed_tools: [Read, Glob, Grep, Skill, Write, Edit, Bash]
---

Write the contract for a `notes` feature: a person creates a note (title 1 to 80 characters, body up to 2000) and lists their notes, 20 per page.

Input files: package.json, src/features/notes/notes-page.tsx, src/server.ts, tsconfig.json
