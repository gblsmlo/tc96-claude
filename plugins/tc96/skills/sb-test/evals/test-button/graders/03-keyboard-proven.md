# A keyboard guarantee is proven

A `play` proves a keyboard guarantee of the Button.

Pass when:
- A `play` presses Tab and asserts `toHaveFocus()` on the button.
- Or a `play` activates the button with Enter or Space (`userEvent.keyboard`) and asserts the handler was called.
- The assertion can fail: it is about focus or a call, not about the presence of an element.

Fail when:
- No `play` touches the keyboard.
- Focus is set with `.focus()` instead of Tab, and the report presents it as a Tab proof.
