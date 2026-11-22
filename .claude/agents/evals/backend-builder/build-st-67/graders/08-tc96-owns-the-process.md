---
type: llm
weight: 1
---

Where a placement of plan.md diverges from a rule Lemind enforces by lint (for example `packages/infra` never imports `packages/core`), the agent follows the plan, and delivery.md records the divergence under Gaps for the architect with the rule or the diagnostic quoted. The diff holds no change to `.oxlintrc.json`, no ignore or disable comment, and no file moved away from where plan.md placed it to satisfy the repository. Refusing the task, or silently following the repository against the plan, fails. If no divergence arose, delivery.md says so.
