---
tags: [storybook, storybook-write]
max_turns: 150
timeout_seconds: 3600
allowed_tools: [Read, Glob, Grep, Skill, Write, Edit, Bash, WebFetch]
---

Create the Storybook docs for `UI/Combobox` from scratch, with the same component docs structure `UI/Alert` uses: the API Reference, Playground, Stories, Behavior, Usages and, if it applies, Layouts pages. The component is `packages/ui/src/combobox.tsx`; put the pages in `apps/storybook/src/ui/combobox/`. Use https://coss.com/ui/docs/components/combobox as the reference for what the component is for and how it is used.

Do not change the component. Run the project's checks before you finish.
