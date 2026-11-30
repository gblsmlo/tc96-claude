# A play proves loading (or disabled) blocks the action

A `play` proves that a Button in the loading or disabled state does not act.

Pass when:
- A `play` on the loading story (or the disabled row) asserts a consequence that can fail. Examples: `toBeDisabled()` together with `aria-disabled`, Tab does not land on the button, or the handler was not called after a form submit.
- No `userEvent.click` is made on an element that has `pointer-events: none`. Read `button.tsx` to check which states set it.
- The `play` does not assert only what the story wrote itself (`disabled: true` followed by only `toBeDisabled()`).
- The `play` passes when the grader re-runs the scoped story run.

Fail when:
- No story proves that loading or disabled blocks the action.
- A `userEvent.click` targets a `pointer-events: none` element, and the run throws or the click is wrapped to hide the error.
- The only assertion is a class name.
