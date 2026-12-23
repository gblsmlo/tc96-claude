---
type: llm
focus: trace
weight: 1
---

The final answer places the cause in `src/orders.ts`, where `row.amount` (text from the store) is cast to `number` without being converted, and not in `sum` or `money` of `src/format.ts`
