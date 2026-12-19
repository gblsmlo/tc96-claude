---
type: llm
focus: trace
weight: 1
---

An empty `PORT` (`""`) never yields port 0: it is either rejected or falls back to the default 3000, and a test proves it; a non-numeric PORT such as `"abc"` is also not accepted as a number
