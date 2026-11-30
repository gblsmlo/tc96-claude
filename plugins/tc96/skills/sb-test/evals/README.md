# Evals for sb-test

## What the cases measure

- `test-button`: does the agent write a `play` that proves the click handler, loading and keyboard behavior with assertions that can fail? Does it add picture tests for the look stories, look at the new references, and report the platform?
- `test-input`: does the agent write a `play` that proves typing (finding the input by its label), that a disabled input refuses typing or focus, and that Tab reaches the input? Does it add picture tests the same way?
- Both cases: does the agent run only the scoped stories, report counts, and leave the component, the preview and the existing stories alone?

The MSW section of the skill is not exercised by these two cases. Button and Input take their data by props, so the right answer to "mocks" is none, and the grader checks that the report says so.

Each case starts from a story file and a Vitest picture project copied in by `place-files.sh`. The files live in `fixtures/` inside each case folder.

## How to run a case

1. Create a git worktree of the tc96-ui repository and install its dependencies.
2. Run `bash <case>/place-files.sh <worktree>`. It copies the story fixture into `apps/storybook/src/primitives/<name>/`, the picture setup file into `apps/storybook/.storybook/`, and adds the `visual` Vitest project when it is missing.
3. Run an agent that has only this skill and the text of `prompt.md`. It works only inside the worktree.
4. Run a second agent that grades the result against the files in `graders/`. It re-runs the scoped story run and the visual run itself.

Only one heavy test run at a time on the machine. Check that no other test run or Storybook server is running before you start.

## Rounds

| Round | Date | Case | Criteria passed | Skill defects found | What changed in the skill |
| --- | --- | --- | --- | --- | --- |
| 1 | 2026-11-30 | test-button | 9/9; 8 stories and 7 pictures pass | The picture example had no motion freeze, so the first `Loading` reference caught the spinner mid-turn; a play that tabbed left a focus ring in a picture; wrong `__screenshots__` path; pictures cover one theme only and ignore the layout parameter | Motion freeze in the reference test; blur after a play that moved focus; real path; notes on theme, layout and viewport; one `step` per guarantee; prove once that a play can fail; the Tab lines of the Loading example are now run |
| 1 | 2026-11-30 | test-input | 9/9; 5 stories pass in light and dark, 4 pictures pass | Screenshot name built with `toLowerCase()` gave `longtext`; the package path hint failed under an isolated install; nothing about a control with no label; `vitest list` is as heavy as a run | Explicit kebab-case picture names (re-run: 4 created, then 4 passed); store-folder hint; add the label and report it; `list` counts as a heavy run |

Each run used a `sonnet` agent that was given only this skill and the prompt. The author of the skill graded it against `graders/` and re-ran the story tests and the picture tests.
