---
tags: [storybook, storybook-write]
max_turns: 120
timeout_seconds: 3600
allowed_tools: [Read, Glob, Grep, Skill, Write, Edit, Bash]
---

Document `UI/Badge` in Storybook with the same component docs structure `UI/Alert` uses: the API Reference, Playground, Stories, Behavior, Usages and, if it applies, Layouts pages. The badge stories are in `apps/storybook/src/ui/badge/` and the component in `packages/ui/src/badge/`.

Keep every guarantee the current badge stories test. Do not change the component. Run the project's checks before you finish.
