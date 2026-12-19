---
tags: [zod-trigger, should]
max_turns: 12
timeout_seconds: 600
allowed_tools: [Read, Glob, Grep, Skill, Write, Edit, Bash]
---

someone sent "paid": true in the POST /invoices JSON and it got stored on the invoice. createInvoice in src/invoices.ts should refuse fields it does not know
