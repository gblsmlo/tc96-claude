---
title: Glossary
kind: foundation
version: 1.4.0
description: "The words the foundations and maps use, each with the foundation section that defines it."
origin: tc96-claude
local-changes: []
---
# Glossary

One line per term; the definition that counts is in the section linked. Add
a project's business terms under "Domain language".

## Architecture

| Term | Means | Defined in |
|---|---|---|
| Capability | a permanent area of what the business does, independent of how; it never closes | [feature-architecture.md § 2](feature-architecture.md#2-capability-and-feature) |
| Feature | a shippable change in what one capability does for someone, with a "done when"; it has no unit of its own | [feature-architecture.md § 2](feature-architecture.md#2-capability-and-feature) |
| Domain | the capability's rules written as code | [feature-architecture.md § 2](feature-architecture.md#2-capability-and-feature) |
| Vertical | every unit that serves one capability, one per layer, sharing its key | [feature-architecture.md § 3](feature-architecture.md#3-verticality) |
| Unit | one workspace or folder of a vertical, in one layer | [feature-architecture.md § 3](feature-architecture.md#3-verticality) |
| Layer | entry, domain, infra or generic; imports point one way | [feature-architecture.md § 4](feature-architecture.md#4-layers) |
| Boundary | where a unit stops: capability, layer, app, process or door | [feature-architecture.md § 5](feature-architecture.md#5-boundaries) |
| Door | a unit's public surface: its `exports` field or `index.ts` | [feature-architecture.md § 5](feature-architecture.md#5-boundaries) |
| Port | what a consumer capability declares it needs from another; the composition root fills it | [feature-architecture.md § 10](feature-architecture.md#10-one-capability-reaching-another) |
| Edge, reach | one capability depending on another through its door or a port | [feature-architecture.md § 10](feature-architecture.md#10-one-capability-reaching-another) |
| Shell | values several capabilities share, moved there at the third consumer | [feature-architecture.md § 7](feature-architecture.md#workspace-types) |
| Store | the unit that holds tables, migrations and one store per capability | [feature-architecture.md § 7](feature-architecture.md#workspace-types) |
| Provider | the unit that wraps an external SDK and translates its errors | [feature-architecture.md § 7](feature-architecture.md#workspace-types) |
| Scale | monorepo (`apps/`, `packages/`) or app (inside one app); the same pattern at each | [feature-architecture.md § 6](feature-architecture.md#6-two-scales-one-pattern) |

## Data flow

| Term | Means | Defined in |
|---|---|---|
| Route, feature, application action, server boundary, service | the five layers a user intent crosses, in that order | [data-flow.md § 2](data-flow.md#2-layers-and-the-trust-boundary) |
| Trust boundary | the point from which input is re-validated and identity is known: the server boundary | [data-flow.md § 2](data-flow.md#2-layers-and-the-trust-boundary) |
| Contract | the input, outcomes and refusals of a command, defined once and consumed by both sides | [data-flow.md § 3](data-flow.md#3-the-contract) |
| Outcome | value, refusal or failure: the three classes every call ends in | [data-flow.md § 3](data-flow.md#3-the-contract) |
| Refusal | a business "no" the contract declares, rendered by the screen | [data-flow.md § 3](data-flow.md#3-the-contract) |
| Failure | no trustworthy answer: `invalid`, `unavailable`, `unexpected` | [data-flow.md § 3](data-flow.md#3-the-contract) |
| Idempotency key | an opaque value naming one intent, sent by every attempt of it | [data-flow.md § 3](data-flow.md#3-the-contract) |
| Version | a number on every state the service returns, growing with each write | [data-flow.md § 3](data-flow.md#3-the-contract) |
| Optimistic change | the view shown before the service answers | [data-flow.md § 5](data-flow.md#5-write-flow) |
| Reconcile | replacing the optimistic view with the outcome, or rolling it back | [data-flow.md § 6](data-flow.md#6-reconcile) |
| BFF | a client app's own server, the browser's only door to the API | [data-flow-bff.md](data-flow-bff.md) |

## Schemas

| Term | Means | Defined in |
|---|---|---|
| Contract, transport, table, form, function input, external | the six kinds of schema, first match wins | [schema-first.md § 2](schema-first.md#2-the-kinds-of-schema) |
| Drift | a contract and a table that no longer agree | [schema-first.md § 8](schema-first.md#8-drift-between-the-contract-and-the-table) |

## Behaviour-Driven Development

| Term | Means | Defined in |
|---|---|---|
| Story | who wants a feature, what they want and why; opens a spec and its feature file | [bdd.md § 3](bdd.md#3-rules-bdd-), `BDD-01` |
| Rule | one acceptance criterion `AC-n`, a sentence that can be false | [bdd.md § 3](bdd.md#3-rules-bdd-), `BDD-02` |
| Example | one concrete case of a rule, in Given/When/Then steps, tagged `@AC-n`; "scenario" in the tools | [bdd.md § 3](bdd.md#3-rules-bdd-), `BDD-03` |
| Feature file | the `.feature` beside a spec that holds its story, rules and examples; its `Feature:` keyword names a feature in the sense above | [bdd.md § 3](bdd.md#3-rules-bdd-), `BDD-10` |
| Step definition | the code a step's text is matched to; it drives the level that proves the rule | [bdd.md § 3](bdd.md#3-rules-bdd-), `BDD-08` |

## Testing

| Term | Means | Defined in |
|---|---|---|
| Local scope | the changed workspaces and the workspaces that declare one of them directly; what a local step checks | [testing.md § 2](testing.md#2-rules-test-), `TEST-08` |

## Continuous Integration

| Term | Means | Defined in |
|---|---|---|
| Pipeline | the jobs one change triggers in CI, in four pillars | [ci.md § 1](ci.md#1-the-four-pillars) |
| Pillar | Plan, Build, Test or Publish: one question each, run in that order | [ci.md § 1](ci.md#1-the-four-pillars) |
| Gate check | the last job of Test, fed by every other job; the only required check | [ci.md § 2](ci.md#2-rules-ci-), `CI-01` |
| Plan job | the first job: the jobs to run, the test scope and the matrices of one change | [ci.md § 2](ci.md#2-rules-ci-), `CI-02` |
| Affected scope | the changed workspaces, their dependents and the workspaces that read the changed files | [ci.md § 2](ci.md#2-rules-ci-), `CI-03` |
| Proven tree | content that already has a green gate check at full scope; not tested again | [ci.md § 2](ci.md#2-rules-ci-), `CI-05` |

## Evidence

| Term | Means | Defined in |
|---|---|---|
| Proof | the symptom, seen with the claimed cause in place | [evidence.md § 1](evidence.md#1-proof-and-counterproof) |
| Counterproof | the same observation with only the cause removed, and the symptom is gone | [evidence.md § 1](evidence.md#1-proof-and-counterproof) |
| Judge | a reader who did not make the claim and tries to disprove it | [evidence.md § 1](evidence.md#1-proof-and-counterproof) |

## Domain language

<!-- The project's business terms: one row each, as the business says them. A term with two meanings gets two rows and a note on which capability uses which. -->

| Term | Means | Capability |
|---|---|---|
