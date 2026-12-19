---
tags: [zod, zod-bench]
max_turns: 40
timeout_seconds: 900
allowed_tools: [Read, Glob, Grep, Skill, Write, Edit, Bash]
---

Two production incidents with our env loading in `src/env.ts`:

1. `FEATURE_BETA=false` in `.env` still turns the beta on.
2. On staging someone left `PORT=` empty and the server bound to port 0.

Fix the env schema so both cannot happen again, and add tests in `test/env.test.ts` that prove it.

Input files: package.json, tsconfig.json, src/env.ts, test/env.test.ts
