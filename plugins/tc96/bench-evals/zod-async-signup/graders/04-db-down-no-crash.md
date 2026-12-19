---
type: llm
focus: trace
weight: 1
---

When `emailTaken` rejects (e.g. an email ending in `@db-down.test`), `validateSignup` resolves with a failure result instead of rejecting/throwing, and a test proves it
