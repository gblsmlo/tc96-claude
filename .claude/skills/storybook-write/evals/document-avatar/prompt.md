---
tags: [storybook, storybook-write]
max_turns: 150
timeout_seconds: 3600
allowed_tools: [Read, Glob, Grep, Skill, Write, Edit, Bash, WebFetch]
---

Create the Storybook docs for `UI/Avatar` from scratch, with the same component docs structure `UI/Alert` uses: the API Reference, Playground, Stories, Behavior, Usages and, if it applies, Layouts pages. The component is `packages/ui/src/avatar.tsx` (`Avatar`, `AvatarImage`, `AvatarFallback`, `AvatarGroup`) and has no `UI/` stories yet; put the pages in `apps/storybook/src/ui/avatar/`. `Elements/Avatar` is a different component: leave it alone. Use https://coss.com/ui/docs/components/avatar as the reference for what the component is for and how it is used.

Do not change the component. Run the project's checks before you finish.
