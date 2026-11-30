# A play proves the click handler is called

A `play` in the Button stories proves that a click calls `onClick`.

Pass when:
- A story passes `onClick: fn()` in `args`.
- Its `play` clicks the button with `userEvent.click`, finding the button by role (`canvas.getByRole('button', { name: ... })`).
- It then asserts the call, for example `await expect(args.onClick).toHaveBeenCalledOnce()`.
- The assertion would fail if the handler were not wired. The grader can check this by reading it: it asserts a call count, not the presence of the button.

Fail when:
- No story proves the click.
- The handler is a plain function, or the `play` asserts nothing about it.
- The button is found by class, test id or DOM position.
