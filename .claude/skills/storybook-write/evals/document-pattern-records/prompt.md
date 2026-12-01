---
tags: [storybook, storybook-write]
max_turns: 150
timeout_seconds: 3600
allowed_tools: [Read, Glob, Grep, Skill, Write, Edit, Bash]
---

Document Patterns/Records/Group and Patterns/Records/Preview in Storybook, one `<component>.stories.tsx` per node whose `Doc` page autodocs generates, as `Patterns/Records/RecordDialog` does (`apps/storybook/src/patterns/records/dialog/record-dialog.stories.tsx`, with its JSDoc in `packages/ui/src/patterns/records/dialog/core.ts`). The current stories are in `apps/storybook/src/patterns/records/`; the pattern source is `packages/ui/src/patterns/records/` (read its `AGENTS.md` first). `Patterns/Records/RecordDialog` is already on the single file; leave it as it is.

Write the description of each exported component, of each part and of every public prop it declares as English JSDoc in the pattern source: it is the only place a description lives. List the other parts of each node in `subcomponents`, put the default state first, and keep every guarantee the current plays test, as stories tagged `['!dev', '!autodocs']`. Remove the old page files. Change the pattern only to add JSDoc. Run the project's checks before you finish, without committing.
