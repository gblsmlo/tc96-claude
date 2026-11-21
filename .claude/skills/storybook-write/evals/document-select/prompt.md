---
tags: [storybook, storybook-write]
max_turns: 150
timeout_seconds: 3600
allowed_tools: [Read, Glob, Grep, Skill, Write, Edit, Bash, WebFetch]
---

Move `UI/Select` to the same component docs structure `UI/Alert` uses: the API Reference, Playground, Stories, Behavior, Usages and, if it applies, Layouts pages, in `apps/storybook/src/ui/select/`. The current stories are `apps/storybook/src/ui/select.stories.tsx` (`UI/Select`); the component is `packages/ui/src/select.tsx`. Use https://coss.com/ui/docs/components/select as the reference for what the component is for and how it is used.

Keep every guarantee the current stories test. Do not change the component. Do not write to `docs/architecture/tc96-parttens.md`. Run the project's checks before you finish.
