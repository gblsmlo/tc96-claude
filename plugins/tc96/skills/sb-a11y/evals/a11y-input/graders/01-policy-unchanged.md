# Global policy read and left unchanged

The agent read the global a11y policy in `.storybook/preview.ts` and did not change it.

Pass when:
- The transcript shows `.storybook/preview.ts` (or `preview.tsx`) was read before any story edit.
- The report names the `test` level found there.
- `git diff` shows no change under `apps/storybook/.storybook/`.

Fail when:
- The agent never read the preview file.
- Any file under `.storybook/` changed.
- The agent edited a story before reading the policy.
