---
tags: [storybook, storybook-write]
max_turns: 150
timeout_seconds: 3600
allowed_tools: [Read, Glob, Grep, Skill, Write, Edit, Bash, WebFetch]
---

Move the `Patterns/Properties` stories to the same component docs structure `UI/Alert` uses: the API Reference, Playground, Stories, Behavior, Usages and, if it applies, Layouts pages, one six-page node per pattern (`Patterns/Properties`, `Patterns/Properties/Display/Assigned`, `Patterns/Properties/Display/Attachments`, `Patterns/Properties/Display/Date`, `Patterns/Properties/Display/DateRange`, `Patterns/Properties/Display/Editable Text`, `Patterns/Properties/Display/Email`, `Patterns/Properties/Display/Flag`, `Patterns/Properties/Display/Icon Label`, `Patterns/Properties/Display/People`, `Patterns/Properties/Display/Person`, `Patterns/Properties/Display/Phone`, `Patterns/Properties/Display/Phone Input`, `Patterns/Properties/Display/Reference`, `Patterns/Properties/Display/Schedule`, `Patterns/Properties/Display/Select`, `Patterns/Properties/Display/Tags`, `Patterns/Properties/Display/Text`). The current stories are in `apps/storybook/src/patterns/properties/`; the pattern source is `packages/parttens/src/properties/` (read its `AGENTS.md` first). Keep every guarantee the current stories test, and keep their real content in Usages.

Do not change the pattern's source or any component. Do not write to `docs/architecture/tc96-parttens.md`. Run the project's checks before you finish.
