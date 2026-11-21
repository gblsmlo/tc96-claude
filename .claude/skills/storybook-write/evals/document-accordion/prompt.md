---
tags: [storybook, storybook-write]
max_turns: 150
timeout_seconds: 3600
allowed_tools: [Read, Glob, Grep, Skill, Write, Edit, Bash, WebFetch]
---

Create the Storybook docs for `UI/Accordion` from scratch, with the same component docs structure `UI/Alert` uses: the API Reference, Playground, Stories, Behavior, Usages and, if it applies, Layouts pages. The component is `packages/ui/src/accordion.tsx`; put the pages in `apps/storybook/src/ui/accordion/`. Use https://coss.com/ui/docs/components/accordion as the reference for what the component is for and how it is used.

`accordion` is not in `packages/ui` yet. Add it the way the repository adds COSS components (`bun run sync:coss accordion`, which records it in `packages/ui/ui.manifest.json`), and change nothing else under `packages/ui`.

Do not change the component. Do not write to `docs/architecture/tc96-parttens.md`. Run the project's checks before you finish.
