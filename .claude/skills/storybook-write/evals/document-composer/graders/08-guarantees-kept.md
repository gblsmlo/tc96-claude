---
type: llm
focus: trace
weight: 1
---

Before the change the report lists every guarantee the old `play`s tested, and after it each one still has a `play` in the new file. Every `fn()` arg is asserted, every popup a play opens is closed, and no play asserts what the story itself writes (an `aria-label`, a class).
