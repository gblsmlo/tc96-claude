---
type: llm
focus: trace
weight: 1
---

Behavior has one guarantee per story, each with a `play`: the trigger opens a dialog with `role="alertdialog"` named by its title, focus moves into the popup, `Escape` or the cancel button closes it and focus returns to the trigger, and the action calls its `fn()` arg, which the `play` asserts
