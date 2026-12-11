# The UX gate

Reviews whether a person can walk the flow the delivery changed, from the diff, the plan and the browser proof. It runs when a user-facing flow changes. Read-only: it never edits, starts a server or opens a browser; the browser already ran once at the junction.

## The brief

Dispatch a `general-purpose` agent, fresh, with this goal and these files only:

- the goal: "Review the changed user flow against the UX rules of `references/ux-gate.md`. Read-only: never write, edit, format, install, start a server or open a browser.";
- this file;
- the diff range on `<board_id>`, limited to the client apps and the UI folder;
- the flow and the public surface of `plan.md`'s `## Design`, and the document's user-facing sections (the story's steps, the feature's benefit);
- `proofs.md`: the browser proof's output, and the trace or screenshot paths when a test failed and was rerun;
- the UI kit's folder, to compare with what already exists.

After it returns, run `git status --porcelain` in the worktree. A changed file is a defect of the gate: write it to the run log and send the agent that owns the path to restore it; the change is never kept.

## Rules

Each rule is checked in the changed files. A finding cites the rule, `file:line`, and the step of the flow where a person meets it.

| ID | Rule | Look for |
| --- | --- | --- |
| `UX-01` | **Every state is shown.** Each screen or component that loads, submits or lists has a loading, an empty, an error and a success state. | a query or mutation whose pending, empty or error branch renders nothing or a raw value |
| `UX-02` | **An action answers.** Every submit, save, delete or toggle gives visible feedback: a pending state on the control, then the result. | a button that stays enabled while pending; a mutation with no success or error message |
| `UX-03` | **A refusal speaks the user's language.** A validation error or a refused action says what happened and what to do, in the app's language, next to where it happened. | an error code, a stack, an English message in a Portuguese app, or a generic "Something went wrong" for a refusal the contract names |
| `UX-04` | **Destructive actions are guarded.** Deleting, revoking or overwriting asks for confirmation or offers an undo, and names what will be lost. | a delete or revoke handler called straight from a click |
| `UX-05` | **The keyboard reaches everything.** Every control is focusable in a logical order, has a visible focus, and a dialog traps and returns focus. | a clickable `div` or `span`, a removed outline with no replacement, a dialog without a focus return |
| `UX-06` | **Every control has a name.** Inputs have labels, icon buttons have an accessible name, and images that carry meaning have alt text. | an input with only a placeholder, an icon button with no `aria-label` |
| `UX-07` | **The flow has a way back.** A person can cancel, go back or leave a step without losing what they typed, unless the plan says otherwise. | a multi-step form with no back or cancel; navigation that drops a filled form with no warning |
| `UX-08` | **The new matches the existing.** The flow uses the UI kit's components and the patterns of the screens around it (placement of the primary action, wording of the same thing, the same icon for the same meaning). | a hand-built button, modal or input where the UI kit has one; two words for one concept across screens |
| `UX-09` | **The words are the domain's.** Labels and messages use the terms of the issue and the contract, not code names. | an enum value, a column name or an internal id shown to a person |
| `UX-10` | **The flow is the plan's.** The steps a person walks are the steps of the flow in `plan.md`'s `## Design` and of the document; a missing, extra or reordered step is a finding. | a screen, step or redirect the plan does not have, or a step of the plan with no screen |

## Report

- **Findings:** one per line, `[LEVEL] UX-NN — path:line — <the step of the flow> — <what a person meets>`. `LEVEL` is `high` when a person cannot finish the flow or loses data (`UX-01` error state, `UX-04`, `UX-05`, `UX-07`, `UX-10`), otherwise `medium`.
- **Not verified:** what needs a real browser to tell (motion, real focus order across pages) and was not in `proofs.md`.
- **Where this may be wrong:** the strongest reason a finding may not be real.
- Last line: `Verdict: block | request changes | approve`.
