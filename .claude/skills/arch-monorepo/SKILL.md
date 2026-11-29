---
name: arch-monorepo
description: 'Use when a TypeScript monorepo cut by business capability needs a structural decision across workspaces — "which capability does this belong to", "where does this feature land", "do we need a new capability package", "can billing use contracts", "what should this package export", "is the monorepo still cut by capability". Names the capability and the feature, lands the feature on its vertical (contract, rules, refusals, gateway, use-case, store, then the apps) without creating a unit for it, connects capabilities port first, door second, never data, and runs an executable probe of the ARCH-* rules (domain purity, doors, browser boundary, store crossings, env reads, keys, lateral fan-in), citing ARCH-* and MONO-* IDs. Not for the inside of one app (arch-app), placement inside a React feature folder (react-structure), dependencies and the lockfile (bun-workspace), or a full monorepo audit with history (monorepo-audit agent).'
source: "[Feature Architecture](../../docs/architecture/feature-architecture.md)"
tags:
  - skill
  - architecture
  - monorepo
  - typescript
---

# arch-monorepo

> **Source:** [Feature Architecture](../../docs/architecture/feature-architecture.md) (concepts, rules, enforcement; § 15 is the skill contract), with the node and edge map in [mental-model.md](../../docs/architecture/mental-model.md) and `MONO-*` in [Monorepo com Bun](../../referencias/monorepo-com-bun-estrutura-e-tooling.md). This skill holds no rule text; what the note says wins.

## Scope

| The question is… | Go to |
| --- | --- |
| which capability owns this? where does this feature land across workspaces? a new capability? can one capability use another? | **this skill** |
| where does this go inside `apps/api`, `apps/admin` or `apps/web`? | `arch-app` |
| where does this file go inside a React feature folder? barrels, aliases? | `react-structure` |
| add a dependency, align a version, the lockfile | `bun-workspace` |
| the HTTP contract of a route | `http-contract`, `elysia-schema` |
| audit the whole monorepo, with the previous audit's history | the `monorepo-audit` agent (it can load this skill) |

The words carry the whole skill: a **capability** is a permanent area of the business and makes units; a **feature** is a shippable change inside one capability and never makes a unit (note § 2). Check note § 14 before imposing the structure: one capability, one app or a prototype does not need it.

## Load

```
ALWAYS                  § 2 (capability and feature) · § 5 (boundaries) · § 11 (ARCH-*)
NAMING A CAPABILITY     § 2 + § 7 "Grow, create or split"
LANDING A FEATURE       § 3 + § 9 (the landing table)
CREATING A CAPABILITY   § 7 (tree, workspace types, capability package) + MONO-06, MONO-07
CONNECTING CAPABILITIES § 10 + MONO-12
AUDITING THE STRUCTURE  § 12 + § 13 + the probe
NEVER                   create a capability without the person's decision (ARCH-03)
```

References: `landing-tree.md` (capability → feature sentence → rows → doors → other capabilities), `probe-guide.md` (each probe, its blind spots, when a hit is not a finding), `example-feature-landing.md` (a feature that crosses two capabilities, landed through a port).

## Routing by task

| Task | Steps |
| --- | --- |
| plan where a feature lands | 1 → 2 → 4 (if it reaches another capability) → 6 |
| create a capability | 1 → 3 → 5 → 6 |
| connect two capabilities | 4 → 5 |
| review or audit the structure | 5 → 6 |

## Step 1 — Name the capability and the feature

In writing, before any file: the capability key, the feature sentence (*who can do what, done when…*), and, if it crosses capabilities, the owner (the one whose contract changes) and the others it reaches. Walk step 1 of `${CLAUDE_SKILL_DIR}/references/landing-tree.md`.

If no capability fits and the four questions of § 2 all say yes, **stop**: propose the capability to the person with the four answers. Never create it on your own (`ARCH-03`).

## Step 2 — Land the feature on its vertical

Walk steps 3 to 5 of `landing-tree.md`: one row per node (contract, rule, refusal, gateway, use-case, door, table, store, provider, drift test), touches or not, file and change. Rows in an app (entry adapter, refusal map, composition, client call, screen) go to `arch-app`.

**No row creates a folder named after the feature** (`ARCH-02`). New exports are listed with their importer; an export with no importer stays private.

## Step 3 — Create a capability (only after the person decided)

One step, so the vertical is born whole (§ 7):

1. `packages/core/<c>/` with `package.json` (`exports`: `.`, `./contract`, `./gateways`; a `typecheck` script, `MONO-07`) and `src/<c>.contract.ts`, `<c>.use-cases.ts`, `<c>.rules.ts`, `<c>.refusals.ts`, `<c>.gateways.ts`, `index.ts`. Create only the files the first feature fills; the key is in every name.
2. The store folder `packages/infra/database/src/<c>/` when the capability stores data, and its table in `schemas/<c>.ts`.
3. Each consumer declares the new package as a dependency (`MONO-06`).
4. The module in each server app and the feature folder in each client that serves it: hand to `arch-app`, with the same key (`ARCH-01`).

## Step 4 — Connect two capabilities

Port first, door second, never data (§ 10):

1. **Port**: the consumer declares an interface in its own `<c>.gateways.ts`; the composition root fills it with the owner's use-case. No package edge between the two.
2. **Door**: the consumer declares the owner as a dependency and imports a type or use-case from its `exports`. Record it: `MONO-12` counts it, and at the third capability the shared piece moves to `core/shared` (`ARCH-13`) or its own package.
3. **Never**: the owner's tables, store or internal files (`ARCH-06`, `ARCH-07`, `ARCH-08`). A read join that must stay is a tradeoff the architect records.

## Step 5 — Probe

```bash
python3 -I "${CLAUDE_SKILL_DIR}/scripts/arch_probes.py" --root <monorepo root>
```

Read the workspace table first: a type marked `*` comes from the workspace's `tc96` manifest, the rest from the path; if a type is wrong (another layout, no manifest), say so before reporting anything. Then the findings, in this order: **P0 enforcement** (a missing gate is the first finding, because every other one returns next PR; a gate other than Biome, such as a workspace of boundary tests, is `info`, and the check is that it runs in CI) → domain purity (`ARCH-04`, `ARCH-10`) → browser boundary (`ARCH-12`) → store crossings (`ARCH-06`, `ARCH-07`) → doors (`ARCH-08`, `MONO-06`) → env (`ARCH-11`) → keys (`ARCH-01`) → fan-in (`MONO-12`). What each hit means and when it is not a finding: `${CLAUDE_SKILL_DIR}/references/probe-guide.md`.

To check that the overrides of note § 13 are on and work, run `bunx biome check .` without `--write`.

## Step 6 — Report

```
`RULE-ID` — file:line
<what is wrong, one sentence>
Fix: <the concrete change>
See Feature Architecture § <section>.
```

Severity comes from the note's § 11 table; do not reclassify. Direction beats aesthetics: `ARCH-04`, `ARCH-09` and `ARCH-12` come before naming. An ID in § 11 → a finding; an antipattern in § 12 without an ID → cite the section; neither → "Suggestions (no rule)". **Never invent an `ARCH-*` ID.** Close with what only reading decides (`ARCH-02`, `ARCH-03`, `ARCH-06` against `ARCH-07`, `ARCH-10`) and whether you read it.

A plan (Steps 1, 2, 4) ends with the output block of `landing-tree.md`: capability, feature, rows, doors, gaps.

## Step 7 — Self-check before delivering

Run the § 15 checklist of the note. Then:

1. Did a folder, package or module get a feature's or a ticket's name?
2. Did a capability come from a screen or a table instead of a business noun?
3. Does any new edge between capabilities go through data instead of a port or a door?
4. Is a reported rule enforceable by Biome but switched off? Then the real finding is the missing configuration.

The probe exits 0, or every remaining finding is listed with its reason. Unverifiable is reported as unverified, never as approved.

## Neighbors

| Layer | Skill |
| --- | --- |
| one app's structure | `arch-app` |
| inside a React feature folder | `react-structure` |
| workspaces, dependencies, lockfile | `bun-workspace` |
| contract and drift test | `http-contract`, `elysia-schema`, `drizzle-zod` |

## Example

`${CLAUDE_SKILL_DIR}/references/example-feature-landing.md`: "do not invoice a cancelled contract". The owner is `billing`, not `contracts`, because billing's contract changes; the fact comes through a port filled in `app.ts`, so the two capability packages never import each other; and the plan surfaces a product gap the issue hid (expired contracts).
