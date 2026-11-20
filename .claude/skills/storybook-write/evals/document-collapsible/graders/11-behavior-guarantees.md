---
type: llm
focus: trace
weight: 1
---

Behavior has one guarantee per story, each with a `play`, covering at least: the trigger toggles the panel and `aria-expanded`, Enter and Space toggle it from the keyboard, a closed panel's content is not exposed, and `onOpenChange` (an `fn()` arg) is asserted
