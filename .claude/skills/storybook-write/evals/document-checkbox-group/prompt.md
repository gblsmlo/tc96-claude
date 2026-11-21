---
tags: [storybook, storybook-write]
max_turns: 150
timeout_seconds: 3600
allowed_tools: [Read, Glob, Grep, Skill, Write, Edit, Bash, WebFetch]
---

Create the Storybook docs for `UI/CheckboxGroup` from scratch, with the same component docs structure `UI/Alert` uses: the API Reference, Playground, Stories, Behavior, Usages and, if it applies, Layouts pages. The component is `packages/ui/src/checkbox-group.tsx`; put the pages in `apps/storybook/src/ui/checkbox-group/`. Use https://coss.com/ui/docs/components/checkbox-group as the reference for what the component is for and how it is used.

`checkbox-group` is not in `packages/ui` yet. Add it the way the repository adds COSS components (`bun run sync:coss checkbox-group`, which records it in `packages/ui/ui.manifest.json`), and change nothing else under `packages/ui`.

Do not change the component. Run the project's checks before you finish.
