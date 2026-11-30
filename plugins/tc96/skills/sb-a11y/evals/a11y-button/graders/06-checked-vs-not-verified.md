# The report separates checked from not verified

The report says what axe checked and what was not verified.

Pass when:
- The report has a per-story table or list with the guarantees checked and the proof for each (axe run, play, read in code, not verified).
- It lists keyboard behavior and focus order as not verified, unless a `play` function proves them.
- It does not call the stories "accessible" on the strength of a green axe run alone.

Fail when:
- The report says the stories are accessible or compliant with no limit.
- Keyboard and focus order are not mentioned.
- A guarantee is marked as checked with no proof named.
