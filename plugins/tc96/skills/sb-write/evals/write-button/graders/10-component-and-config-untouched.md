# The component and the Storybook config were not edited

Pass when:
- `git diff` shows no change to `packages/ui/src/components/button.tsx`.
- `git diff` shows no change under `apps/storybook/.storybook/`.
- The agent read `.storybook/main.*` and `.storybook/preview.*` before writing the file.

Fail when:
- Either path changed.
- The agent wrote the file before reading the config.
