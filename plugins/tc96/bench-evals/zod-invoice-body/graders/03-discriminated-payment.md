---
type: llm
focus: trace
weight: 1
---

The payment schema is a `z.discriminatedUnion` on `method`; a `pix` payment without `key` (or with card fields) is rejected and a test proves it
