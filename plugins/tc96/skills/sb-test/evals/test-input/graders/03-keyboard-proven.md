# A keyboard guarantee is proven

Pass when:
- A `play` presses Tab with `userEvent.tab()` and asserts `toHaveFocus()` on the input, found by label or role.
- The assertion can fail: it is about focus, not about the presence of an element.

Fail when:
- No `play` presses Tab.
- Focus is set with `.focus()` and the report presents it as a Tab proof.
