# Example — landing a feature that crosses capabilities

Request, as the issue states it: *"The finance team should not be able to issue an invoice for a contract that was cancelled. Today they can, and the client gets billed."*

The repository is shaped like [Feature Architecture](../../../docs/architecture/feature-architecture.md) § 7, with the `contracts` capability of § 9 and a `billing` capability that issues invoices.

## Step 1 — Capability

- Two capabilities appear: `contracts` (the status) and `billing` (the invoice).
- What changes? A new refusal when issuing an invoice. `contracts` does not change at all: its status already exists.
- **Owner: `billing`**, because its contract changes (a new refusal on `issueInvoice`). `contracts` is reached, not changed.

A tempting wrong answer: "it is about contracts, so it goes in `contracts`". The rule that changes is about invoices; putting it in `contracts` would make `contracts` know what an invoice is.

## Step 2 — Feature sentence

*A finance user cannot issue an invoice for a contract that is not active, and it is done when the attempt returns 409 `contract-not-active` and no invoice row is written.*

## Step 3 — Rows

| Row | File | Change |
| --- | --- | --- |
| Refusal | `core/billing/src/billing.refusals.ts` | add `{ kind: 'contract-not-active'; contractId }` |
| Gateway | `core/billing/src/billing.gateways.ts` | add `ContractStatusPort { isActive(contractId): Promise<boolean> }` |
| Rule | `core/billing/src/billing.rules.ts` | none: the check is one line in the use-case and has no decision of its own |
| Use-case | `core/billing/src/billing.use-cases.ts` | `issueInvoice` asks the port first and returns the refusal |
| Contract | `core/billing/src/billing.contract.ts` | none: the body is unchanged; the new 409 is documented by the route |
| Table, store | — | none |
| Composition | `apps/api/src/app.ts` | fill `contractStatus` with `contracts.getContract` |
| Refusal map | `apps/api/src/features/billing/billing.refusals.ts` | `contract-not-active` → 409 |
| Route | `apps/api/src/features/billing/billing.routes.ts` | add 409 to the `response` map |
| Client | `apps/admin/src/features/billing/components/issue-invoice-dialog.tsx` | show the 409 problem's title |

No folder is created. `core/billing` does not declare `@acme/core-contracts`: the only edge between the two capabilities lives in `app.ts`.

## Step 4 — Doors

| Export | Importer | Reason |
| --- | --- | --- |
| `ContractStatusPort` (type, `core/billing` `.`) | `apps/api/src/app.ts` | the composition root fills it |

`contracts` exports nothing new: `getContract` was already on its `.` door.

## Step 5 — Other capabilities

- Port first: `ContractStatusPort` in `billing`, filled by `contracts.getContract` in `app.ts`. **Taken.**
- Door second: `core/billing` importing `ContractsUseCases` from `@acme/core-contracts`. Not needed; it would add a lateral edge that `MONO-12` counts.
- Data never: `billing.store.ts` selecting `contracts.status`. Rejected: a migration of the contracts table would break billing silently (`ARCH-07`).

## Probe after the build

```
$ python3 -I .claude/skills/arch-monorepo/scripts/arch_probes.py --root .
...
== lateral edges between capabilities (MONO-12)
(none)

== findings

0 findings: none
```

Had the builder chosen the data path, the probe would have printed:

```
high	ARCH-07	packages/infra/database/src/billing/billing.store.ts:4	store of 'billing' imports the table of 'contracts': a read is a recorded tradeoff, a write is ARCH-06
```

## What the plan says

```
Capability: billing (owner); others reached: contracts via port (ContractStatusPort)
Feature: A finance user cannot issue an invoice for a contract that is not active; done when the attempt returns 409 contract-not-active and no invoice row is written.
| Row | File | Change |   (the table of step 3)
Doors: ContractStatusPort — apps/api/src/app.ts — the composition root fills it
Gaps: should an expired contract (not only cancelled) also block the invoice? The issue says "cancelled"; the rule as written blocks every non-active status. Product decides.
```

The gap is the most valuable line: the issue said *cancelled*, and `status !== 'active'` also blocks *expired*. The architecture made the question visible; it does not answer it.
