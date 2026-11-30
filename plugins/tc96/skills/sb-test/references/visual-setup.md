# Visual comparison setup with Vitest

The picture test below applies to any project that already has a Vitest picture project. The setup (sections 1 and 2) is only for a project with no visual comparison, and only after the person agreed. Do not install or change anything before they agree.

This setup was run for real with Storybook 10.6.1 and Vitest 4.1.11 in browser mode with Playwright. Confirm each import and option in the installed versions before you copy it (`node_modules/@vitest/browser`, `node_modules/storybook`, the official docs).

The stories are reused in a plain Vitest test. The Storybook Vitest project only collects story files, so the picture test needs a project of its own.

## 0. The picture test

```tsx
// src/primitives/button/button.visual.test.tsx
import { composeStories } from '@storybook/react-vite'
import { expect, test } from 'vitest'
import { page } from 'vitest/browser'
import * as stories from './button.stories.tsx'

const { Variants, Sizes, States, Loading } = composeStories(stories)

const freezeMotion = document.createElement('style')
freezeMotion.textContent =
  '*, *::before, *::after { animation: none !important; transition: none !important }'
document.head.append(freezeMotion)

const pictures = [
  ['button-variants', Variants],
  ['button-sizes', Sizes],
  ['button-states', States],
  ['button-loading', Loading],
] as const

for (const [name, Story] of pictures) {
  test(name, async () => {
    await Story.run()
    await expect
      .element(page.elementLocator(document.body))
      .toMatchScreenshot(name)
  })
}
```

Each picture has an explicit kebab-case name, so `LongText` becomes `button-long-text`.

The style tag stops every animation and transition. Without it a spinner is photographed mid-turn and the picture is not stable.

What to expect from these pictures:

- A story run this way is not centered and does not use Storybook's layout parameter. The picture is the story at the top left of the test browser's viewport (about 333 x 720 in the run above). A wide story wraps or is cut. That is stable, so it is fine.
- The story renders in the preview's default theme only. A project with two themes gets one of them from this test. Say in the report which theme the pictures cover and which they do not.
- The story's `play` runs before the picture. If it left the focus on an element, the picture has a focus ring.

The sections below set up the Vitest project that runs it.

## 1. A Vitest project for pictures

Add it next to the existing Storybook projects, inside `test.projects` in `vitest.config.ts`:

```ts
// vitest.config.ts, inside test.projects
{
  extends: true,
  test: {
    name: 'visual',
    include: ['src/**/*.visual.test.tsx'],
    setupFiles: ['.storybook/vitest.visual.setup.ts'],
    browser: {
      enabled: true,
      headless: true,
      provider: playwright(),
      instances: [{ browser: 'chromium' }],
    },
  },
}
```

`playwright` comes from `import { playwright } from '@vitest/browser-playwright'`.

## 2. A setup file

```ts
// .storybook/vitest.visual.setup.ts
import { setProjectAnnotations } from '@storybook/react-vite'
import preview from './preview.ts'

setProjectAnnotations([preview])
```

With this file the stories render with the preview's decorators and global styles, in the preview's default theme.

## 3. Run

```sh
bunx vitest run --project=visual src/primitives/button
```

The path filter matches by substring of the file path. List what it selects before you run it, as the steps in SKILL.md say.

The first run creates the reference images and fails by design. See "Visual comparison" in SKILL.md for what to do next.
