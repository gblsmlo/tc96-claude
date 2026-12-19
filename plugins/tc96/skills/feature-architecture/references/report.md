# Audit report

## A finding

Use the format of [Feature Architecture](../../../docs/architecture/feature-architecture.md) § 15, with the severity and the challenger's verdict added to the first line. The ID lets the reader open the rule instead of trusting a paraphrase, and the verdict tells them how much weight the finding carries.

```
`ARCH-04` — packages/core/contracts/src/contracts.use-cases.ts:3 — critical — kept
The domain imports drizzle-orm to query contracts.
Fix: declare `findById` in contracts.gateways.ts and implement it in infra/database/src/contracts/contracts.store.ts.
See Feature Architecture § 4.
```

## Severity and order

The severity is the rule's own, from § 11. A rule owned elsewhere (`MONO-*`, `REACT-ARCH-*`) keeps its owner's severity. Sort critical, then high, then medium. Within a level, list the monorepo scale before the app scale, because a wrong arrow between packages costs more to undo than one inside an app. List unverified findings apart, after the kept ones.

## The report, in this order

1. **Verdict.** One line: the structure follows the note, follows it with findings, or is cut by technical role.
2. **Trees.** The inventory of each scale, as a tree.
3. **Findings.** Kept, then unverified, then how many were dropped.
4. **Staged plan.** One capability per step, each green before the next (`MONO-10`). When the enforcement of § 13 is missing, it is step one: without it, every later move can quietly slide back.
5. **Agents.** Each one run, with its model, scale and duration.
6. **Not checked.** Each rule no agent could verify, and why.
