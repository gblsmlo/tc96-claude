---
title: Architecture in React
description: Map of the architectural decisions of a React app and the note that answers each one.
aliases:
  - Arquitetura em React
tags:
  - frontend
  - react
  - architecture
docs:
---
# Architecture

## Contents

- [1. The five decision axes](#1-the-five-decision-axes)
- [2. Map: each axis and its entry note](#2-map-each-axis-and-its-entry-note)
- [3. Order of decisions](#3-order-of-decisions)
- [4. The decision adopted for physical organization](#4-the-decision-adopted-for-physical-organization)
- [5. Use by an agent](#5-use-by-an-agent)

A map of the architectural decisions in a React application and of the note that answers each one. This page
**routes**; the content lives in the notes it points to.

React is a rendering library. It defines how the UI is described and reconciled, and
deliberately does **not** take a position on folders, routing, data fetching, caching or module boundaries.
"Architecture in React" is, almost entirely, the set of decisions React left open — and
that someone will make anyway, by omission if not by choice.

That is why order matters: decisions made by omission become ownerless coupling.

---

## 1. The five decision axes

| Axis | The question it answers |
| --- | --- |
| **State ownership** | Who owns each piece of data and where it lives |
| **Physical organization and boundaries** | Where the code lives and who may import whom |
| **Data flow and contracts** | How data crosses layers and how that is verified |
| **Failure boundaries** | What happens when something breaks, and where the failure stops |
| **Verification** | What keeps the architecture from eroding without anyone noticing |

The axes are independent. A project can have exemplary feature folders and no caching
policy at all — and it will suffer just the same.

---

## 2. Map: each axis and its entry note

### State ownership

| Decision | Entry note |
| --- | --- |
| Where to put each piece of state | [React - Patterns](react-patterns.md) § 2 |
| Don't store what can be computed | [React - Patterns](react-patterns.md) § 2 — `REACT-PAT-01` |
| Separate local, remote and persisted | [React - Patterns](react-patterns.md) § 2 |
| Server data is not global state | [React.js](react-js.md) § 8 · [React - Patterns](react-patterns.md) § 2 |
| Freshness and invalidation policy | `tanstack-query` |
| Data in the browser needs a version | [React - Patterns](react-patterns.md) § 2 |
| API reference | [React - State and Reactivity](react-state-and-reactivity.md) |

### Physical organization and boundaries

| Decision | Entry note |
| --- | --- |
| Group by domain, not by type | [Feature Architecture](../../foundations/feature-architecture.md) § 3 |
| **Full structure, rules and enforcement** | **[Feature Architecture](../../foundations/feature-architecture.md)** (structure, enforcement) · **[React feature folder](react-feature-folder.md)** (`REACT-ARCH-*`) |
| A module's public surface | [React feature folder](react-feature-folder.md) § 2 — `REACT-ARCH-02` |
| When to extract into the shared layer | [React feature folder](react-feature-folder.md) § 4 — `REACT-ARCH-08` |
| Composition instead of configuration | [React - Patterns](react-patterns.md) § 3 |
| Boundary inside the component | [React - Patterns](react-patterns.md) § 6 |
| Cohesion and coupling, in general | [Feature Architecture](../../foundations/feature-architecture.md) § 3 |

### Data flow and contracts

| Decision | Entry note |
| --- | --- |
| Direction of data | [React - Patterns](react-patterns.md) § 7 |
| Verifiable contract between front end and back end | [Schema First](../../foundations/schema-first.md) |
| **Who owns each decision at the server boundary** | **`software-architect` (`BFF-*`)** |
| When code becomes a package, and what CI needs to verify | `bun-workspace` · `monorepo-auditor` (`MONO-*`) |
| Where to validate, and how many times | [Feature Architecture](../../foundations/feature-architecture.md) § 8.2 |
| Runtime schema | [Schema First](../../foundations/schema-first.md) § 2 |
| Capture separate from validation | [Feature Architecture](../../foundations/feature-architecture.md) § 8.2 · [React Hook Form](react-hook-form.md) |
| Extract synchronization | [React - Effects and Synchronization](react-effects-and-synchronization.md) |
| Trust boundary on the server | [React - Server Components and Directives](react-server-components-and-directives.md) § 3 |
| Route, loader and data fetching | `tanstack-router` |

### Failure boundaries

| Decision | Entry note |
| --- | --- |
| Expected × unexpected error | [React - Suspense and Async](react-suspense-and-async.md) § 4 |
| Isolate rendering failure | [React - Patterns](react-patterns.md) § 6 · [React - Suspense and Async](react-suspense-and-async.md) § 4 |
| Revert an optimistic change | [React - Forms and Actions](react-forms-and-actions.md) § 5 · `tanstack-query` |
| Async and loading states | [React - Suspense and Async](react-suspense-and-async.md) |

### Verification

| Decision | Entry note |
| --- | --- |
| Test behavior, not implementation | `test-review` |
| Boundary verified by lint | [Feature Architecture](../../foundations/feature-architecture.md) § 13 |
| Normative React rules | [React - Rules of React](react-rules-of-react.md) |
| Purity as a precondition | [React - Rules of React](react-rules-of-react.md) § 2 |

---

## 3. Order of decisions

Not every decision costs the same to undo. Decide early what is expensive to reverse; postpone the rest until
there is evidence.

| Order | Decision | Cost to reverse |
| --- | --- | --- |
| 1 | Direction of dependency between layers | **high** — cuts across all the code |
| 2 | Where remote data lives | **high** — changes every component that consumes it |
| 3 | Contracts and validation at the boundary | **high** — without them, the error shows up far from the cause |
| 4 | Physical organization into features | medium — moving a file is mechanical if the barrel exists |
| 5 | Internal structure of each feature | low — local to the feature |
| 6 | Extraction into the shared layer | low — and it should be postponed on purpose |

Item 6 is the one most commonly done ahead of time and the one that costs the most when done ahead of time: an abstraction created at the
second consumer has an invented contract, and the third case arrives demanding a flag.

A corollary: **folder structure is not the first decision.** It is the fourth. Projects that start
by drawing the directory tend to have pretty boundaries with inverted dependencies running across them.

---

## 4. The decision adopted for physical organization

[Feature Architecture](../../foundations/feature-architecture.md) — the app cut by capability, with the same key as the domain, a single dependency
direction `routes → features → generic`, and checks in `bun lint` (§ 8.2, § 13). Inside each
capability folder, [React feature folder](react-feature-folder.md) — `index.ts` as the public API and the `REACT-ARCH-*` rules.

They are the **default entry** for writing or reviewing React code structure in this family; the
skill contract is Feature Architecture § 15, carried by `feature-architecture` and `feature-scaffold`.

---

## 5. Use by an agent

This page is a **router**, not a source. An agent must not cite it as a rule — it has no
normative IDs. It answers a single question: *which note to open for this decision*.

```
STRUCTURE / IMPORT / FOLDER DECISION
  → [React feature folder](react-feature-folder.md) § 4 (rules) · [Feature Architecture](../../foundations/feature-architecture.md) § 8.2 (tree) and § 15 (contract)

DECISION INSIDE THE COMPONENT
  → [React - Patterns](react-patterns.md)

NORMATIVE REACT RULE
  → [React - Rules of React](react-rules-of-react.md) and [React.js](react-js.md) § 6

API LOOKUP
  → [React.js](react-js.md) § 4 (API map) → the indicated satellite
```

The family's source hierarchy, from strongest to weakest: verified tool
documentation (`verificado-em` in the frontmatter) → router
pages, like this one, that only point and have no ID. A divergence between a router page and a verified doc
is a bug in the page. See [React.js](react-js.md) § 7, and `react-developer` as an example of a skill
that implements that contract.

**Three exceptions, explicit.** [Feature Architecture](../../foundations/feature-architecture.md) with [React feature folder](react-feature-folder.md),
the server-boundary decision (`BFF-*`, owned by `software-architect`) and the monorepo layout (`MONO-*`, owned by `monorepo-auditor`) are
**normative**: they have citable IDs (`REACT-ARCH-*`, `BFF-*` and `MONO-*`), invariants and a
skill contract — unlike this page, which only routes. The difference is not where the file
lives: it is that they don't summarize a tool's external documentation, but record a decision
of this house, with conventions that only exist in this project. A page with a skill contract is citable
as a rule; this page, which only routes, is not. When a tool doc contradicts one of these
three on a verifiable fact — Biome behavior, the TanStack API — the doc wins and the normative
page is corrected.
