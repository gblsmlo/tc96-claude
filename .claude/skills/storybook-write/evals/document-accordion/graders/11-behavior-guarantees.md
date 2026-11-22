---
type: llm
focus: trace
weight: 1
---

Behavior covers at least: a trigger expands and collapses its panel and reports `aria-expanded`, the panel is named by its trigger, `multiple` lets more than one panel stay open while the default keeps one, the keyboard (Enter, Space) toggles a focused trigger and the arrow keys do not move focus (Base UI 1.8.0 dropped arrow navigation), and a disabled item ignores presses; every `onValueChange` is asserted
