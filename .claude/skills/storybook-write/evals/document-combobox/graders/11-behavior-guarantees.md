---
type: llm
focus: trace
weight: 1
---

Behavior has one guarantee per story, each with a `play` that closes any popup it opened: typing filters the list, arrow keys and Enter select an item and close the list, the empty state shows when nothing matches, and the selection callback (an `fn()` arg) is asserted
