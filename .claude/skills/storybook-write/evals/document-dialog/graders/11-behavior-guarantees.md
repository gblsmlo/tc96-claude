---
type: llm
focus: trace
weight: 1
---

Behavior covers at least: the trigger opens a `role="dialog"` named by its title, focus moves inside, Escape and the close button close it and return focus to the trigger, an outside press closes it (or not, as the source decides), and `onOpenChange` (an `fn()`) is asserted
