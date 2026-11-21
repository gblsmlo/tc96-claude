---
tags: [storybook, storybook-write]
max_turns: 150
timeout_seconds: 3600
allowed_tools: [Read, Glob, Grep, Skill, Write, Edit, Bash, WebFetch]
---

Move `UI/Input` to the same component docs structure `UI/Alert` uses: the API Reference, Playground, Stories, Behavior, Usages and, if it applies, Layouts pages, in `apps/storybook/src/ui/input/`. The current stories are `apps/storybook/src/ui/input.stories.tsx` (`UI/Input`), `input-sizes.stories.tsx` (`UI/Input/Sizes`) and `input-patterns.stories.tsx` (`UI/Input/Patterns`); the component is `packages/ui/src/input.tsx`. Use https://coss.com/ui/docs/components/input as the reference for what the component is for and how it is used.

Keep every guarantee the current stories test. Do not change the component. Do not write to `docs/architecture/tc96-parttens.md`. Run the project's checks before you finish.
