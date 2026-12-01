---
tags: [storybook, storybook-write]
max_turns: 120
timeout_seconds: 3600
allowed_tools: [Read, Glob, Grep, Skill, Write, Edit, Bash]
---

Document `Primitives/DatePicker` in Storybook in one `date-picker.stories.tsx` whose `Doc` page autodocs generates, as `Primitives/Alert` does (`apps/storybook/src/primitives/alert/alert.stories.tsx`, with its JSDoc in `packages/ui/src/components/alert/alert.tsx`). The current stories are in `apps/storybook/src/primitives/date-picker/`; the component is `packages/ui/src/components/calendar.tsx` and `packages/ui/src/components/popover.tsx`. There is no `DatePicker` component: the stories compose `Calendar`, `Popover`, `InputGroup`, `Field` and `Button`. Set `component` to `Calendar`, list the other parts the stories render in `subcomponents`, and add JSDoc only to `Calendar` and `Popover` where a public prop they declare has none.

Write the description of the component, of each exported part and of every public prop it declares as English JSDoc in the component source: it is the only place a description lives. List the other parts in `subcomponents`, put the default state first, and keep every guarantee the current plays test, as stories tagged `['!dev', '!autodocs']`. Remove the old page files. Change the component only to add JSDoc. Run the project's checks before you finish, without committing.
