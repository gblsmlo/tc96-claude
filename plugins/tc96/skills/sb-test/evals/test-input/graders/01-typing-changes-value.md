# A play proves typing changes the value

Pass when:
- A `play` types into the input with `userEvent.type` and asserts the result with `toHaveValue(...)`.
- The input is found by its label (`canvas.getByLabelText(...)`) or by role and name (`getByRole('textbox', { name: ... })`).
- The typed text and the asserted value are the same string, and the assertion fails if the input ignored the typing.

Fail when:
- No story proves typing.
- The input is found by class, test id, placeholder or DOM position.
- The assertion is only that the input exists.
