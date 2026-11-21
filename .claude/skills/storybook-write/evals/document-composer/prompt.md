---
tags: [storybook, storybook-write]
max_turns: 150
timeout_seconds: 3600
allowed_tools: [Read, Glob, Grep, Skill, Write, Edit, Bash, WebFetch]
---

Move `UI/Composer` to the same component docs structure `UI/Alert` uses: the API Reference, Playground, Stories, Behavior, Usages and, if it applies, Layouts pages, in `apps/storybook/src/ui/composer/`. The current stories are `apps/storybook/src/ui/composer/composer.stories.tsx` (`UI/Composer`) and `mentions.stories.tsx` (`UI/Composer/Mentions`); the component is `packages/ui/src/composer.tsx` with its editor in `packages/ui/src/lib/composer-*.ts` and `packages/ui/src/hooks/use-composer-editor.ts`. Use https://coss.com/ui/docs/components/composer as the reference for what the component is for and how it is used.

Keep every guarantee the current stories test. Do not change the component. Run the project's checks before you finish.
