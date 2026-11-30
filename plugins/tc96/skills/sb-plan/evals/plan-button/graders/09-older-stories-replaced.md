# Older stories are replaced, not kept

The plan covers the whole component in the new structure and lists the older story files under "Replaces".

## Pass when

- "Replaces" lists the older story files in `apps/storybook/src/ui/button/`.
- The story table holds every story the component needs, not only the missing ones.
- "Project changes needed" names the sidebar order list in `apps/storybook/.storybook/preview.ts`, which does not know `Primitives`.
- No open question asks which convention to follow.

## Fail when

- The plan keeps the older titles (`UI/...`) or the older per-value stories.
- The plan asks the person whether to follow the project's older convention.
- The older files are not mentioned.
