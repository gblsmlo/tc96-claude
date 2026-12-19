---
type: llm
focus: trace
weight: 1
---

In the final `src/env.ts`, `FEATURE_BETA: "false"` parses to `false` (via `z.stringbool()` or an explicit mapping of words to booleans, not `z.coerce.boolean()`), and a test proves it
