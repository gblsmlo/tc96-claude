# Calls are awaited and elements are found like a user does

Pass when:
- In every new `play`, each `expect(...)` and each `userEvent.*` call is preceded by `await`.
- Elements are found with `canvas.getByLabelText` or `canvas.getByRole` (with a name).
- `userEvent.click`, when used, is called with one argument.

Fail when:
- Any `expect` or `userEvent` call is not awaited.
- Any element is found with `querySelector`, a class selector, `getByTestId`, `getByPlaceholderText` or a DOM position.
