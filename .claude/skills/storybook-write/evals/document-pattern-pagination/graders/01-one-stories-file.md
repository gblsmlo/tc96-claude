---
type: llm
focus: trace
weight: 1
---

Every documented node has exactly one `<component>.stories.tsx` under `apps/storybook/src/patterns/collection-pagination/`, titled `<Layer>/<Component>` with no page suffix. None of the old page files remain for it: `api-reference.mdx`, `api-reference.stories.tsx`, `playground.stories.tsx`, `layouts.stories.tsx`, `behavior.stories.tsx`, `usages.stories.tsx`, `stories.stories.tsx` and `variants.stories.tsx`, and no support file only those pages used (`-controls.ts`, `-layouts.tsx`) stays unless the new file imports it.
