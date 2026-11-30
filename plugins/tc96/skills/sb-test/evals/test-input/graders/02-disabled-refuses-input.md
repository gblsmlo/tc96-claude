# A play proves the disabled input refuses typing or focus

Pass when:
- A `play` on the story that shows the disabled input asserts a consequence that can fail. Examples: Tab does not land on it (`not.toHaveFocus()`), or its value stays empty after the attempt.
- The `play` does not assert only `toBeDisabled()` when the story itself passes `disabled`.
- No `userEvent.click` is made on an element that has `pointer-events: none`. Read `input.tsx` to check.
- The `play` passes when the grader re-runs the scoped story run.

Fail when:
- No `play` covers the disabled input.
- The only assertion is the `disabled` attribute or a class name.
- A click on a `pointer-events: none` element makes the run throw.
