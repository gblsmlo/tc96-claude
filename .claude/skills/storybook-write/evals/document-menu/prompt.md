---
tags: [storybook, storybook-write]
max_turns: 150
timeout_seconds: 3600
allowed_tools: [Read, Glob, Grep, Skill, Write, Edit, Bash, WebFetch]
---

Move `UI/Menu` to the same component docs structure `UI/Alert` uses: the API Reference, Playground, Stories, Behavior, Usages and, if it applies, Layouts pages, in `apps/storybook/src/ui/menu/`. The current stories are in that folder: `menu.stories.tsx` (`UI/Menu`), `behavior.stories.tsx`, `usages.stories.tsx`, the per-part `api-reference/*.stories.tsx` (`UI/Menu/API Reference/<Part>`) and `menu-api.ts`. The component is `packages/ui/src/menu/menu.tsx`; its own docs (`AGENTS.md`, `ACCESSIBILITY.md`, `TOKENS.md`) are in that folder. Use https://coss.com/ui/docs/components/menu as the reference for what the component is for and how it is used.

Keep every guarantee the current stories test. The component's own docs may be updated where they name its Storybook pages. Do not change the component. Do not write to `docs/architecture/tc96-parttens.md`. Run the project's checks before you finish.
