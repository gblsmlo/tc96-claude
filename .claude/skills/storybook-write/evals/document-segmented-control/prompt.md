---
tags: [storybook, storybook-write]
max_turns: 150
timeout_seconds: 3600
allowed_tools: [Read, Glob, Grep, Skill, Write, Edit, Bash, WebFetch]
---

Create the Storybook docs for `UI/SegmentedControl` from scratch, with the same component docs structure `UI/Alert` uses: the API Reference, Playground, Stories, Behavior, Usages and, if it applies, Layouts pages. The component is `packages/ui/src/segmented-control.tsx`; put the pages in `apps/storybook/src/ui/segmented-control/`. Use https://coss.com/ui/docs/components/segmented-control as the reference for what the component is for and how it is used.

Do not change the component. Do not write to `docs/architecture/tc96-parttens.md`. Run the project's checks before you finish.
