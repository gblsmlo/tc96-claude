---
tags: [storybook, storybook-write]
max_turns: 150
timeout_seconds: 3600
allowed_tools: [Read, Glob, Grep, Skill, Write, Edit, Bash, WebFetch]
---

Move `UI/Calendar` to the same component docs structure `UI/Alert` uses: the API Reference, Playground, Stories, Behavior, Usages and Layouts pages, in `apps/storybook/src/ui/calendar/`. The current stories are `apps/storybook/src/ui/calendar.stories.tsx`; the component is `packages/ui/src/calendar.tsx`. Use https://coss.com/ui/docs/components/calendar as the reference for the calendar.

Keep the existing layouts: do not create new ones. The usages follow the same rule: only the existing compositions, no new usages. Keep every guarantee the current stories test. Do not change the component. Run the project's checks before you finish.
