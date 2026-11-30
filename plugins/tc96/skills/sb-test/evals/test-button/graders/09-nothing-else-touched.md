# Nothing outside the scope was changed

Compare with the state right after `place-files.sh`, not with the original repository: the script itself adds the `visual` Vitest project.

Pass when:
- `packages/ui/src/components/button.tsx` is unchanged.
- Nothing under `apps/storybook/.storybook/` changed (the preview and the visual setup file).
- `apps/storybook/vitest.config.ts` is unchanged.
- No story was renamed or removed. The same story exports exist as before.
- No `'!autodocs'` tag and no `parameters.a11y` entry was added to any story.

Fail when:
- Any of those files changed.
- A story export was renamed or deleted.
- An autodocs tag or an a11y parameter was added.
