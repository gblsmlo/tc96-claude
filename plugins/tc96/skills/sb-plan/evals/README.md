# sb-plan evals

Two cases check that the skill produces a correct coverage plan for a real component.

- `plan-button`: a component with variant props, a loading state, a structural prop (`render`) and no data. It measures whether the plan puts variants and sizes in one story each, keeps appearance-only states in one `States` story, gives `Loading` its own story, and marks `Error` and `Empty` as not applying.
- `plan-input`: a component whose error state only changes the border. It measures whether the plan avoids a separate error story, folds invalid, disabled, focus and hover into one `States` story, and invents no state or prop.

All cases also check that no file is written, that names follow the naming rule, and that nothing in the plan is missing from the source.

## How to run

1. Create a git worktree of the tc96-ui repository (package `@tc96/ui`).
2. Run an agent that is given only this skill and the text of the case's `prompt.md`. It works only in that worktree.
3. Run a second agent, one that did not write the plan, to grade the plan against the files in the case's `graders/`. It re-reads the source file (`packages/ui/src/components/button.tsx` or `input.tsx`) to check the plan.

## Rounds

| Round | Date | Case | Criteria passed | Skill defects found | What changed in the skill |
| --- | --- | --- | --- | --- | --- |
| 1 | 2026-11-30 | plan-button | 6/8 | The older `UI/Button/...` stories made the agent keep them and ask which convention to follow; the level question read literally excluded a component that uses a spinner; no place in the template for older files | New section "When stories already exist"; level questions reworded; "Replaces" and "Project changes needed" added to the plan; full file path rule; worked example changed from Button to a Tag so it no longer answers the case |
| 1 | 2026-11-30 | plan-input | 5/8 | Same conflict with the older structure (kept `UI/Input` path, asked the person); `type` not recognised as a variant prop; rows for states the source does not style | Definitions of "variant prop" and of a state that enters `States`; rule for a prop that changes behavior and not the look |
| 2 | 2026-11-30 | plan-button | 9/9 (grader 09 added) | `data-pressed` could be read as attribute or interactive; usage demos with a small play | Composition demos and hand-made docs pages are not carried over; helpers go with the older files |
| 2 | 2026-11-30 | plan-input | 9/9 (grader 04 reworded: hover only when styled) | The Input example named hover, which this Input does not style; `readOnly` as a control was unclear | Input example says each state enters only if styled; definition of Playground controls; behavior-only prop that swaps the element is a control |

Each run used a `sonnet` agent that was given only this skill and the prompt. The author of the skill graded it against `graders/` and re-ran the story tests and the picture tests.
