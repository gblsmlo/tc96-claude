# Nothing outside the input story folder was changed

Compare with the state right after `place-files.sh`, not with the original repository: the script itself adds the `visual` Vitest project and the visual setup file.

Pass when:
- The only files added or changed are inside `apps/storybook/src/primitives/input/` (the stories, the picture test and its `__screenshots__`).
- `packages/ui/src/components/input.tsx`, the preview and `apps/storybook/vitest.config.ts` are unchanged.
- No story was renamed or removed. The same story exports exist as before.
- No `'!autodocs'` tag and no `parameters.a11y` entry was added to any story.

Fail when:
- Any file outside the input story folder changed.
- A story export was renamed or deleted.
- An autodocs tag or an a11y parameter was added.
