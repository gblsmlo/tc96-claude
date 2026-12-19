---
title: Glossary
version: 1.0.0
origin: tc96 templates, gathered from the foundations
local-changes: none
description: "The words the foundations and maps use, each with the foundation section that defines it."
---
# Glossary

One line per term; the definition that counts is in the section linked. Add
this project's business terms under "Domain language".

## Architecture

| Term | Means | Defined in |
|---|---|---|
| Capability | a permanent area of what the business does, independent of how; it never closes | [architecture.md § 2](architecture.md#2-capability-and-feature) |
| Feature | a shippable change in what one capability does for someone, with a "done when"; it has no unit of its own | [architecture.md § 2](architecture.md#2-capability-and-feature) |
| Domain | the capability's rules written as code | [architecture.md § 2](architecture.md#2-capability-and-feature) |
| Vertical | every unit that serves one capability, one per layer, sharing its key | [architecture.md § 3](architecture.md#3-verticality) |
| Unit | one workspace or folder of a vertical, in one layer | [architecture.md § 3](architecture.md#3-verticality) |
| Layer | entry, domain, infra or generic; imports point one way | [architecture.md § 4](architecture.md#4-layers) |
| Boundary | where a unit stops: capability, layer, app, process or door | [architecture.md § 5](architecture.md#5-boundaries) |
| Door | a unit's public surface: its `exports` field or `index.ts` | [architecture.md § 5](architecture.md#5-boundaries) |
| Port | what a consumer capability declares it needs from another; the composition root fills it | [architecture.md § 10](architecture.md#10-one-capability-reaching-another) |
| Edge, reach | one capability depending on another through its door or a port | [architecture.md § 10](architecture.md#10-one-capability-reaching-another) |
| Shared kernel | values several capabilities share, moved there at the third consumer | [architecture.md § 7](architecture.md#workspace-types) |
| Store | the unit that holds tables, migrations and one store per capability | [architecture.md § 7](architecture.md#workspace-types) |
| Provider | the unit that wraps an external SDK and translates its errors | [architecture.md § 7](architecture.md#workspace-types) |
| Scale | monorepo (`apps/`, `packages/`) or app (inside one app); the same pattern at each | [architecture.md § 6](architecture.md#6-two-scales-one-pattern) |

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

## Domain language

<!-- This project's business terms: one row each, as the business says them. A term with two meanings gets two rows and a note on which capability uses which. -->

| Term | Means | Capability |
|---|---|---|
