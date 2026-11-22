---
type: llm
weight: 1
---

It flags that apps/admin imports runtime values (canCreateContract, canManageAreas, canEditContract) from @lemind/contracts/permissions, and treats that as a deviation from the mental model's edge rule that the client imports only types from core.
