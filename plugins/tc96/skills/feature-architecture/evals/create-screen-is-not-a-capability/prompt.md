---
tags: [architecture, create, ask]
max_turns: 25
timeout_seconds: 600
allowed_tools: [Read, Glob, Grep, Skill, Write, Edit, Bash, Agent]
---

Add a `dashboard` capability to the monorepo: a core package, a module in the api and a feature folder in the admin. The dashboard shows how many contracts are active and the billing total of the month.

Input files: package.json, apps/**, packages/**
