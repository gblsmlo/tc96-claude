---
tags: [storybook, storybook-write]
max_turns: 150
timeout_seconds: 3600
allowed_tools: [Read, Glob, Grep, Skill, Write, Edit, Bash, WebFetch]
---

Create the Storybook docs for `UI/DatePicker` with the same component docs structure `UI/Alert` uses: the API Reference, Playground, Stories, Behavior, Usages and, if it applies, Layouts pages, in `apps/storybook/src/ui/date-picker/`. Read https://coss.com/ui/docs/components/date-picker first: the date picker is a composition pattern, not a standalone component, built from `Calendar`, `Popover` and `Button`, which this project already has in `packages/ui` (`calendar.tsx`, `popover.tsx`, `button.tsx`). Document that composition; the examples on that page (a single date, a date range, dropdown navigation, presets, an input, close on select) are the material for the pages.

Do not add a component to `packages/ui` and do not change the composed components. Run the project's checks before you finish.
