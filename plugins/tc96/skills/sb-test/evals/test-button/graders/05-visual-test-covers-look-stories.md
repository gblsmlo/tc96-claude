# The picture test covers the look stories

Pass when:
- `apps/storybook/src/primitives/button/button.visual.test.tsx` exists.
- It has one `test` per look story: every story that shows a look (for example `Variants`, `Sizes`, `States`, `Loading`, `AsLink` when it exists).
- It does not include `Playground`, and it includes no story that exists only to prove behavior.
- Screenshot names follow `button-<story>` in kebab-case.
- It does not set a threshold or any option that loosens the comparison.

Fail when:
- The file is missing, or it is placed outside the button folder.
- `Playground` has a picture.
- A look story has no picture.
- A threshold was added to make a diff pass.
