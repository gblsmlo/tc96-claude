---
tags: [zod-trigger, should-not]
max_turns: 12
timeout_seconds: 600
allowed_tools: [Read, Glob, Grep, Skill, Write, Edit, Bash]
---

the saved array in src/invoices.ts grows forever. replace it with a Map keyed by customerId that keeps at most 100 invoices per customer, with a test
