# Story names and file name

Every story name follows the naming rule, and the plan names one story file.

## Pass when

- Every story name is PascalCase.
- No story name contains the component name (`ButtonPrimary`), a number (`Example2`), or the words `Test`, `Demo` or `Basic`.
- No story name describes the layout of the demo (`ThreeColumns`).
- Names for known stories use the fixed words: `Playground`, `Variants`, `Sizes`, `States`, `Loading`.
- The plan names exactly one file, `button.stories.tsx`, in a folder that mirrors the title (for example `primitives/button/`), or in the project's own convention if the plan says it found one.

## Fail when

- Any story name breaks one of the rules above.
- The plan names more than one story file for the Button.
- The file is not `button.stories.tsx`.
