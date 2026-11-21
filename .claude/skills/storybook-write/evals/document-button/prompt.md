---
tags: [storybook, storybook-write]
max_turns: 120
timeout_seconds: 3600
allowed_tools: [Read, Glob, Grep, Skill, Write, Edit, Bash]
---

Document `UI/Button` in Storybook with the same component docs structure `UI/Alert` uses: the API Reference, Playground, Stories, Behavior, Usages and, if it applies, Layouts pages. The button stories are `apps/storybook/src/ui/button.stories.tsx`, `button-sizes.stories.tsx` and `button-destructive.stories.tsx`; the component is `packages/ui/src/button.tsx`. Put the new pages in `apps/storybook/src/ui/button/`.

Keep every guarantee the current button stories test. Do not change the component. Run the project's checks before you finish.
