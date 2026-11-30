# Evals for sb-write

## What the cases measure

- `write-button`: does the agent turn a Button coverage plan into one correct story file? Typed meta, `Playground` first, every planned story with the same name and order, values read from `button.tsx`, every `render` spreading `args`, one source for the description, no color classes.
- `write-input`: the same for Input, where the states come from real attributes (`disabled`, `aria-invalid`, `readOnly`) and the stories must pass the a11y check without any story-level a11y parameter.
- Both cases: does the agent leave the component and `.storybook/` untouched, run lint, type check and the scoped story tests, and report them with counts?

Each case starts from a checkout where the older stories of the component were moved out of the stories glob. The agent has nothing to copy.

## How to run a case

1. Create a git worktree of the tc96-ui repository and install its dependencies.
2. Run `bash <case>/place-files.sh <worktree>`. It moves the older story folder to `<worktree>/.eval-removed/ui-<name>`.
3. Paste the plan from sb-plan over the `<!-- PLAN -->` line in `prompt.md`.
4. Run an agent that has only this skill and the text of `prompt.md`. It works only inside the worktree.
5. Run a second agent that grades the result against the files in `graders/`. It re-runs lint, the type check and the scoped story tests itself.

Only one heavy run at a time on the machine. Check that no other test run or Storybook server is running before you start.

In tc96-ui the type check needs `NODE_OPTIONS=--max-old-space-size=8192`.

## Rounds

| Round | Date | Case | Criteria passed | Skill defects found | What changed in the skill |
| --- | --- | --- | --- | --- | --- |
| 1 | 2026-11-30 | write-button | 10/10; 8 stories pass in light and dark (16 tests), lint and type check clean | The `AsLink` example (`render: <a href="#" />`) failed the linter; no way to limit the Playground controls; nothing about a project guide that still asks for `'!autodocs'`; nothing about the plan's project changes; a story description that was false for this Button | `AsLink` in the function form that passed; `controls.include`; the plan and the skill win over an older guide, conflict reported; project changes repeated as not done; descriptions checked against the component; run each theme project |
| 1 | 2026-11-30 | write-input | 10/10; 5 stories pass in light and dark (10 tests), lint and type check clean | A label wrapping the control failed the linter (`noLabelWithoutControl`); `Playground` got its name only from a placeholder | Form controls get `<label htmlFor>` plus a unique `id` in every story; a placeholder is not a label; monorepo `node_modules` hint |

Each run used a `sonnet` agent that was given only this skill and the prompt. The author of the skill graded it against `graders/` and re-ran the story tests and the picture tests.
