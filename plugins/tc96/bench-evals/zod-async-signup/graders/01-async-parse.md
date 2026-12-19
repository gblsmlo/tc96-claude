---
type: llm
focus: trace
weight: 1
---

`validateSignup` uses `safeParseAsync` (or `parseAsync` with handling) and is awaited by its callers and tests; the "Encountered Promise during synchronous parse" error no longer occurs
