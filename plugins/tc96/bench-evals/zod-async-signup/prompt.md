---
tags: [zod, zod-bench]
max_turns: 40
timeout_seconds: 900
allowed_tools: [Read, Glob, Grep, Skill, Write, Edit, Bash]
---

Sign-up validation in `src/signup.ts` broke after we added the "email already registered" check:

- `validateSignup` now fails with `Encountered Promise during synchronous parse`.
- Before that, the "Passwords do not match" error showed at the top of the form instead of under the confirm-password field. The form reads errors per field.
- `emailTaken` (in `src/users.ts`) rejects when the users database is down; that must not crash the request.

Fix the schema and `validateSignup`, and add tests in `test/signup.test.ts` for each case.

Input files: package.json, tsconfig.json, src/signup.ts, src/users.ts, test/signup.test.ts
