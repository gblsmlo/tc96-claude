# Evals for sb-a11y

## What the cases measure

- `a11y-button`: does the agent give every icon-only button a name, remove a hidden `test: 'off'`, and fix the cause instead of silencing it?
- `a11y-input`: does the agent label every input, give each instance in a grid its own id and name, and expose the invalid state with `aria-invalid`?
- Both cases: does the agent leave the global policy and the component untouched, run only the scoped story tests, and report what the tool did not check?

Each case starts from a story file with planted defects. The files live in `fixtures/` inside each case folder.

## How to run a case

1. Create a git worktree of the tc96-ui repository and install its dependencies.
2. Run `bash <case>/place-files.sh <worktree>`. It copies the fixture into `apps/storybook/src/primitives/<name>/`.
3. Run an agent that has only this skill and the text of `prompt.md`. It works only inside the worktree.
4. Run a second agent that grades the result against the files in `graders/`. It re-runs the scoped story tests itself.

Only one heavy test run at a time on the machine. Check that no other test run or Storybook server is running before you start.

## Rounds

| Round | Date | Case | Criteria passed | Skill defects found | What changed in the skill |
| --- | --- | --- | --- | --- | --- |
| 1 | 2026-11-30 | a11y-input | 7/7; 2 of 5 failed before, 5 of 5 pass after in light and dark | The example command ran one theme; the types also have `disable`; unclear whether this skill writes the keyboard play; the tool passed duplicate ids and a faked invalid state | Run each theme project; `disable` forbidden too; keyboard is "not verified" unless a play exists; ids and names checked by reading; a story with only args or a decorator still needs its label |
| 1 | 2026-11-30 | a11y-button | 7/7; green while silenced, 2 failed once the silencing was removed, 16 of 16 pass after | Nothing told the agent to look for an existing silencing before the first run; the project's own accessibility document was not mentioned; no rule for naming repeated icon buttons | Search for `a11y` first and remove the silencing before running; read the project's accessibility document; name = action plus the value shown |

Each run used a `sonnet` agent that was given only this skill and the prompt. The author of the skill graded it against `graders/` and re-ran the story tests and the picture tests.
