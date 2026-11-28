---
name: arch-app
description: 'Use when one app of a TypeScript monorepo cut by capability needs a structural decision, a server (apps/api, apps/worker) or a client (apps/web, apps/admin) — "where does this route go", "create the module for this capability", "where are use-cases built", "can the admin import this from core", "where does the API client live", "web and admin need the same thing". Decides the app''s capability folders (features/<c> in every app) with the domain''s keys, a client''s pages, layouts, hooks and config, keeps the app a thin adapter (rules in core, storage only in the composition root, one problem format, one typed API client, only types and the isomorphic contract from the server side) and runs the app-scale probe, citing ARCH-APP-* and ARCH-* IDs. Not for decisions across workspaces (arch-monorepo), placement inside a React feature folder (react-structure), writing a route or a screen (elysia-build, react-developer), or a verdict on a diff (backend-review, frontend-review).'
source: "[Feature Architecture](../../docs/architecture/feature-architecture.md)"
tags:
  - skill
  - architecture
  - monorepo
  - typescript
---

# arch-app

> **Source:** [Feature Architecture](../../docs/architecture/feature-architecture.md) § 8 (the app scale) and § 11 (`ARCH-APP-*`); § 15 is the skill contract. Inside a React feature folder, [Feature-Based Architecture](../../docs/react/feature-based-architecture.md) and `react-structure` decide. This skill holds no rule text; what the note says wins.

## Scope

| The question is… | Go to |
| --- | --- |
| where does this go inside `apps/api`, `apps/worker`, `apps/admin` or `apps/web`? what may this app import? | **this skill** |
| which capability owns this? a new capability? one capability using another? | `arch-monorepo` |
| which subfolder of `features/<c>/`, the barrel, aliases, the route file's size | `react-structure` |
| how to write the Elysia route, its schema, the Eden call | `elysia-build`, `elysia-schema`, `elysia-eden` |
| how to write the component or the Hook | `react-developer` |

An app is a **thin adapter** for its runtime: it receives the outside world, composes and presents. What the product decides about its data lives in `core` (`ARCH-APP-01`). The capability and its key come from `arch-monorepo`; this skill only places the app's part of the vertical.

## Load

```
ALWAYS                  § 8 (the app scale) · § 11 (ARCH-APP-*, ARCH-09, ARCH-11, ARCH-12)
SERVER APP              § 8.1 + § 9 (route, refusal map, composition)
CLIENT APP              § 8.2 + § 9 (api client, mutation) + react-structure inside the feature folder
TWO CLIENTS             § 8.3 + MONO-01
AUDITING AN APP         § 12 + § 13 + the probe with --app
NEVER                   put a business rule in an app (ARCH-APP-01)
```

References: `app-placement.md` (which app, then a lookup per piece for server, client and two clients, plus stalled answers), `example-app-review.md` (a client PR with a folder per feature, a value import from core and a second API client). The probe and its guide live in `arch-monorepo` (`${CLAUDE_SKILL_DIR}/../arch-monorepo/`).

## Routing by task

| Task | Steps |
| --- | --- |
| place a piece in an app | 1 → 2 → 5 |
| open a capability's folder in an app | 1 → 3 → 4 → 5 |
| decide what web and admin share | 1 → 2 (two clients) |
| review or audit an app | 1 → 4 → 5 |

## Step 1 — Identify the app

Kind (server or client) from its `package.json`, the capabilities it serves (the folders under `src/features/`, in a server as in a client) and the capability keys in `packages/core/`. The first table of `${CLAUDE_SKILL_DIR}/references/app-placement.md`.

## Step 2 — Place the piece

Walk the server or client table of `app-placement.md`. The piece goes in its capability's folder, under the domain's key; the app's generic layer (`http/` on a server; `layouts/`, `components/`, `hooks/` and `config/` on a client) takes only what knows no capability. On a client, once the piece is in `features/<c>/`, `react-structure` places it inside.

A client screen is a page per state in `features/<c>/pages/` (the list, one item, nothing yet, failed), each wrapping a layout of `src/layouts/` that draws the frame and provides its store by context; the router's file only mounts the page. Words and fixed values come from `src/config/`. The writing rules and the stalled answers are in the "Writing a page and its layout" section of `app-placement.md` (`ARCH-APP-08`, `-09`, `-10`).

Three decisions always point outside the app: a business decision goes to `core/<c>` (`ARCH-APP-01`), a store or provider client is built only in `app.ts` (`ARCH-APP-03`, `ARCH-APP-04`), and a payload type is derived, never written (`ARCH-APP-06`).

## Step 3 — Open a capability's folder

Only for a capability that exists in `packages/core/` (or that the person decided to create, through `arch-monorepo`), with the same key (`ARCH-01`, `ARCH-APP-02`).

- **Server**: `src/features/<c>/` with `<c>.routes.ts`, `<c>.refusals.ts` and `index.ts`; mount it in `app.ts` with the use-cases built there.
- **Client**: `src/features/<c>/` born with `index.ts` only; each subfolder opens with its first file (`react-structure`).

Never a folder named after a feature, a ticket or a screen (`ARCH-02`).

## Step 4 — Probe

```bash
python3 -I "${CLAUDE_SKILL_DIR}/../arch-monorepo/scripts/arch_probes.py" --root <monorepo root> --app apps/<name>
```

On a client, also run `react-structure`'s import probes on `apps/<name>/src`. Order of the findings: enforcement (`MONO-11`) → browser boundary (`ARCH-12`) → storage in a module (`ARCH-APP-03`) → doors (`ARCH-08`) → API clients (`ARCH-APP-06`) → keys (`ARCH-01`, `ARCH-APP-02`). What each hit means and when it is not a finding: `${CLAUDE_SKILL_DIR}/../arch-monorepo/references/probe-guide.md`.

## Step 5 — Report and self-check

```
`RULE-ID` — file:line
<what is wrong, one sentence>
Fix: <the concrete change>
See Feature Architecture § <section>.
```

The structural finding comes first: a folder in the wrong place changes every path below it. Then the boundary (`ARCH-12`, `ARCH-APP-03`), then the rest. A `REACT-ARCH-*` finding is reported as `react-structure`'s. Never invent an ID.

Before delivering:

- [ ] Every new file is in `features/<c>/` under the domain's key, or in the app's generic layer if it knows no capability
- [ ] A client screen has a page per state, each wrapping a layout; no layout knows a capability or keeps a module-level store (`ARCH-APP-08`, `ARCH-APP-09`)
- [ ] No word or fixed value is written inline in a client screen: they come from `config/` (`ARCH-APP-10`)
- [ ] No business decision was written in the app (`ARCH-APP-01`)
- [ ] A server module imports no storage and builds no use-case (`ARCH-APP-03`, `ARCH-APP-04`)
- [ ] A refusal reaches HTTP only through the module's refusal map (`ARCH-APP-05`)
- [ ] A client has one API client, imports only types from the API, and from `core` only types or the values of the isomorphic contract entry (`ARCH-APP-06`, `ARCH-12`)
- [ ] No client imports another client (`ARCH-APP-07`)
- [ ] The probe with `--app` exits 0, or every remaining finding is listed with its reason; the app's typecheck and `biome check` pass

## Neighbors

| Layer | Skill |
| --- | --- |
| across workspaces, capabilities | `arch-monorepo` |
| inside a React feature folder | `react-structure` |
| the route and its schema · the Eden call | `elysia-build`, `elysia-schema` · `elysia-eden` |
| the component · the form | `react-developer` · `react-hook-form` |

## Example

`${CLAUDE_SKILL_DIR}/references/example-app-review.md`: a client PR that opens `features/cancel-contract/`, imports the contract's Zod schema as a value and builds a second Eden client. The folder per feature is reported first, because moving the files changes every other path; the value import and the duplicate client follow; the route's state is left to `react-structure`.
