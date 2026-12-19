# Capabilities

<!-- One row per capability. What a capability is, and the four questions before adding one: tc96 Feature Architecture § 2. A new capability is the product owner's decision. -->

| Capability | Owns (data no other writes) | Domain | Store | Server apps | Client apps | Doc |
|---|---|---|---|---|---|---|
| billing | | `packages/core/billing` | | | | [billing.md](billing.md) |

## Edges between capabilities

<!-- How one capability reaches another, and when a shared piece moves: tc96 Feature Architecture § 10. -->

| Consumer | Owner | Through (port or door) | What | Consumers of the owner |
|---|---|---|---|---|

Definitions: [tc96 Feature Architecture § 2](https://github.com/gblsmlo/tc96-claude/blob/main/plugins/tc96/docs/architecture/feature-architecture.md#2-capability-and-feature),
[§ 10](https://github.com/gblsmlo/tc96-claude/blob/main/plugins/tc96/docs/architecture/feature-architecture.md#10-one-capability-reaching-another).
