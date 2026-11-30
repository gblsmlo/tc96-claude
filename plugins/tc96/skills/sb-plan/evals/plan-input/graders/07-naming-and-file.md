# Story names and file name

Every story name follows the naming rule, and the plan names one story file.

## Pass when

- Every story name is PascalCase.
- No story name contains the component name (`InputDefault`), a number (`Example2`), or the words `Test`, `Demo` or `Basic`.
- No story name describes the layout of the demo (`SideBySide`).
- Names for known stories use the fixed words: `Playground`, `Sizes`, `States`.
- A story that exists for a structural or hard case (for example a search or file input) is named by what the component becomes, such as `Search` or `File`, not by the demo.
- The plan names exactly one file, `input.stories.tsx`, in a folder that mirrors the title (for example `primitives/input/`), or in the project's own convention if the plan says it found one.

## Fail when

- Any story name breaks one of the rules above.
- The plan names more than one story file for the Input.
- The file is not `input.stories.tsx`.
