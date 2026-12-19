---
description: One check per SCH-* rule of Schema First, by kind of schema, with what each scan answers and the severity of a finding.
---

# Checklist

The rule's body is Schema First § 11
([../../../docs/schema-first/README.md](../../../docs/schema-first/README.md)).
"Kind" is the row of its § 2. "Scan" names the scan line that answers the
row; the row is still read when the scan finds nothing.

## 1 The checks

| # | Rule | Kinds | Check | Scan |
| --- | --- | --- | --- | --- |
| 1 | `SCH-01` | all | each schema has a kind and sits in that kind's place: a contract value outside the contract file, a form schema in the API, a table schema in a client app fail | — |
| 2 | `SCH-02` | 1 | in a PR or branch that adds a command, the contract changes in the same change as, or before, the route, the table and the screen that use it (`git log --format=%h\ %s <base>..HEAD -- <files>`) | — |
| 3 | `SCH-03` | all | no `type` or `interface` restates a schema's fields; payload types are `z.output`, `z.infer`, `typeof S.static` or inferred from the route | Zod scan (`ZOD-PARSE-03`) |
| 4 | `SCH-04` | 2-5 | every derived schema derives from its source (Schema First § 4 table); a field list that repeats the contract's or the table's is a copy. Search the contract's field names in the other files of the capability | drizzle-zod scan (`DRZ-ZOD-01`) |
| 5 | `SCH-05` | 1 | the contract file and every relative file it reaches import only Zod and other contract entries, type-only imports included | entry check |
| 6 | `SCH-06` | 1, 3, 5 | each input schema lists only fields this caller sets; owner, author, tenant, version, server timestamps, counters and workflow state are absent unless the spec says this caller sets them; unknown keys are refused (`strictObject` or `.strict()`) | drizzle-zod scan (`DRZ-ZOD-03`), Zod scan |
| 7 | `SCH-07` | 1, 3 | each output schema lists only fields this caller may see; no `password`, `hash`, `token`, `secret`, internal key or internal version | drizzle-zod scan (`DRZ-ZOD-03`) |
| 8 | `SCH-08` | 1, 2, 3 | the contract has no `z.coerce` and no transport detail; a param, query or header is coerced by its transport schema; no `new Date()`, `Number()` or `parseInt` around a parse | Zod scan, drizzle-zod scan (`DRZ-ZOD-04`) |
| 9 | `SCH-09` | 1, 3 | a contract that mirrors a table has a drift test in persistence (proofs.md § 4 of `schema-write`); a contract with a route has a route drift test (§ 5); a missing one is a finding, an `Owed` one in the PR text is not | — |
| 10 | `SCH-10` | 1 | against `<base>`: a removed or renamed field, a narrower rule, an optional field made required, a refusal removed. Each one lists its consumers and the person's yes in the PR text | — |
| 11 | `SCH-11` | all | each rule a schema states (a bound, an enum, `.strict`, a refinement) has a test with an accepted and a refused case | — |

## 2 Severity

| Severity | When |
| --- | --- |
| critical | the rule's severity in Schema First § 11 is critical, and the line is reachable by a caller |
| high | the rule's severity is high; or a critical rule on a line no caller reaches yet (a schema not yet wired) |
| medium | the rule's severity is medium |
| low | the code passes the rule but the place or the name will mislead the next reader (a form schema in `types/`) |
