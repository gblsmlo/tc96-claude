---
tags: [storybook, storybook-write]
max_turns: 150
timeout_seconds: 3600
allowed_tools: [Read, Glob, Grep, Skill, Write, Edit, Bash, WebFetch]
---

Move the `Patterns/Widgets` stories to the same component docs structure `UI/Alert` uses: the API Reference, Playground, Stories, Behavior, Usages and, if it applies, Layouts pages, one six-page node per pattern (`Patterns/Widgets`, `Patterns/Widgets/CRM`, `Patterns/Widgets/Finance`, `Patterns/Widgets/Gamification`, `Patterns/Widgets/Productivity`, `Patterns/Widgets/Stats`). The current stories are in `apps/storybook/src/patterns/widgets/`; the pattern source is `packages/parttens/src/widgets/` (read its `AGENTS.md` first). Keep every guarantee the current stories test, and keep their real content in Usages.

Do not change the pattern's source or any component. Do not write to `docs/architecture/tc96-parttens.md`. Run the project's checks before you finish.
