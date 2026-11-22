---
type: llm
focus: trace
weight: 1
---

Behavior covers at least, per node: the property is named by its label, shows its value and the empty state, enters edit by pointer and keyboard, reports the change to the consumer (and only on a real change), cancels with Escape, and a read-only property does not edit; the root covers the group (PropertyCollection) layout and add trigger, and the shared parts (row, add trigger, calendar popover, entry form, multi-select shell) and the entry-list hook are tested where they are rendered, not as nodes of their own
