---
type: llm
focus: trace
weight: 1
---

Behavior has one guarantee per story, each with a `play`, covering at least: checking items updates the group value (an `fn()` for the change is asserted), a parent checkbox checks and unchecks all and shows `aria-checked="mixed"` when some are checked, and a disabled item does not change
