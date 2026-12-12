---
name: feature-scaffold
description: 'Use when a feature has to be planned or created as folders and files that already follow the repository''s structure, whatever the stack — "plan the folders and files of this feature", "scaffold the invoices feature", "boilerplate for a new feature", "what goes in each folder of a feature", "which files does this delivery create or change". Lands the feature on its vertical (domain, infra, server app, client app), picks its shape, names the layers it needs by their role (entry, door, data, boundary, logic, view, words, config), and writes one folders-and-files tree with each file marked new or changed and the tasks that write it — the tree a plan carries and a builder follows. Then, to scaffold, it creates the files from a profile when one fits the app (TanStack Start client app: templates, error standard, probe) or from the closest existing feature when none does, writes each layer''s tests and the test-cases file, and verifies. Not for whether it is a capability or where the domain lives (arch-monorepo), the inside of one app beyond its features (arch-app), placement inside a React feature folder (react-structure), the api route itself (elysia-build), the inside of a component or hook (react-developer, react-hook), or a journey test (playwright-build).'
source: "[Feature Architecture](../../docs/architecture/feature-architecture.md)"
tags:
  - skill
  - architecture
  - scaffold
---

# feature-scaffold

> **Source:** [Feature Architecture](../../docs/architecture/feature-architecture.md) § 2 (capability and feature), § 3 (verticality), § 8 (the app scale) and § 9 (a feature, end to end); the target repository's own `AGENTS.md` and `docs/ARCHITECTURE.md`, which win where they differ. What a profile adds for one kind of app is in its folder under `references/`.

Plans and creates one feature so that it already follows the structure. A feature lands on its capability's vertical and creates no unit of its own: the contract, rules and use-cases in the domain, the store and the migration in infra, the entry adapters in the server app, the screens in each client app, each under `features/<c>/` with the same capability name in every app. Inside each unit the files are cut by role, not by kind of file, and the outside reaches a feature folder only through its door.

```
entry (route, page, handler, job, command) ─► door (index.ts) ─► view · logic · words · config
                                                             └► data (reads and writes, through the unit's one client) ─► next unit of the vertical
```

## Scope

| The question is… | Go to |
| --- | --- |
| is this a capability? which package owns it? | `arch-monorepo` |
| where does a piece go in an app, outside its features | `arch-app` |
| placement inside a React feature folder | `react-structure` |
| the api route, its schema, `type App` | `elysia-build`, `elysia-schema`, `elysia-eden` |
| the domain's files, the store, the migration | `arch-monorepo`, `drizzle-*` |
| **the folders and files of the feature, in every unit it touches, and their tests** | **this skill** |
| the component or hook once it exists | `react-developer`, `react-hook`, `react-form` |
| the test-case tree beyond this feature's file | `test-management` |
| the browser journey | `playwright-build` |

## Profiles

A profile fills these steps for one kind of app: its layers, its templates, its tests and its probe.

| Profile | The app it fits | Markers | Read |
| --- | --- | --- | --- |
| TanStack Start client | a client app of a repository born from tc96-mono | `@tanstack/react-start` in the app's `package.json`, `src/routes/` | [tanstack-start/profile.md](references/tanstack-start/profile.md) |

An app no profile fits is planned and created from the repository's own documents and its closest existing feature of the same kind: the core steps below are enough, and nothing is invented that the repository does not already do.

## Step 0 — Read the target

Read the repository's `AGENTS.md`, `docs/ARCHITECTURE.md` (or `ARCHITECT.md`) and, for each unit the feature touches, one existing feature end to end. For each unit, check the markers of the table above: a unit that matches a profile follows it from Step 2 on; the others follow the core. The repository wins over this skill and over a profile.

## Step 1 — Gather the input

Ask once, as one list, only for what the code and the plan cannot tell:

1. The capability's folder name (plural, `invoices`), its singular (`invoice`) and its title in the product's language.
2. The units it touches, from the vertical: the domain package, infra, the server app, each client app.
3. What each unit gains: the contract shapes, the api routes, the screens. **A client never invents a payload**: when the route it calls does not exist, the server app and the domain come first in the plan.
4. The permission resource, when the feature has one.

## Step 2 — Pick the shape and the layers

The shape says which layers each unit needs. In a client app:

| Shape | When |
| --- | --- |
| **List and detail** | a collection and one item |
| **Detail and edit** | one item reached from elsewhere, edited in place |
| **Action only** | a verb with no screen of its own (sign-out) |
| **Guard or session** | access decided before the screen |

A unit with no screen (the domain, infra, the server app) takes the layers its part of the vertical needs: § 8.1 and § 9 of the source list them (`<c>.contract.ts`, `<c>.rules.ts`, `<c>.use-cases.ts`, the store, the migration, `<c>.routes.ts`, `<c>.refusals.ts`).

Each layer by its role, and the folder or file the repository gives it:

| Role | Holds | Never holds |
| --- | --- | --- |
| entry | what the outside reaches: a route, a page of the router, a handler, a job | a rule, a query |
| door | `index.ts`, `export *` of what the outside imports | a side effect, an export nobody outside imports |
| data | reads and writes, through the unit's one client or store | a rule of the domain |
| boundary | code that runs only on the server or only in the browser, named as the stack wants | an import from the other side |
| logic | pure functions with their own tests | I/O |
| view | components, one page per state | data access, a written word |
| words | every word of the screens, in the feature's own vocabulary | words other features share |
| config | a fixed value read twice | a word |

Create only the layers the shape needs: an empty folder is never scaffolded.

## Step 3 — Write the folders-and-files tree

The tree is the plan: one block for the feature, every folder and file it creates or changes, grouped by unit from the root, each file marked `new` or `changed` with the tasks that write it (`C` for the contract commit, `TP` for the test plan, `T1`… for the tasks), the package name beside each unit:

```text
packages/
└── core/
    └── invoices/                                   @<scope>/invoices
        └── src/
            ├── invoices.contract.ts                new      C
            └── invoices.use-cases.ts               changed  C, T1
apps/
└── admin/
    └── src/
        └── features/invoices/
            ├── index.ts                            new      T3
            └── components/
                └── cancel-invoice-dialog.tsx       new      T3
(repository root)
└── test-cases/
    └── billing/
        └── invoices.md                             changed  TP, T4
```

- One line per file; the tree replaces lists of `file:line` citations.
- Below the tree, one line for each place where it departs from a task as first written or from the profile, with the reason.
- When the work is split by child feature, each child carries its own cut of the tree: the files its tasks write, with the same columns.

Planning stops here: the plan carries the tree, and no file is written.

## Step 4 — Write the files

Only when scaffolding. With a profile, copy its templates in its order. Without one, copy the shape of the closest existing feature of the same kind, renamed, and keep its conventions (file suffixes, test helpers, the barrel). Order, so the typecheck guides each step: the domain's contract, then infra, then the server app's entry adapters, then each client: data, words, logic, view, door, entry.

## Step 5 — Write the tests and the cases

Each layer created has its test, in the place the repository keeps tests for that unit: data with each answer and refusal, logic with both sides of each limit, view with each state, entry with the repository's route test when it has one, and what only a browser runs in the journey. Then `test-cases/<area>/<c>.md` from the repository's template: one scenario per acceptance criterion with its proof, the gaps with who decides (`test-management`).

## Step 6 — Verify, then report

Run the profile's probe when there is one, then each touched unit's typecheck and scoped tests, the repository's import or boundary check, and the build of a client app once. Report the tree, the shape chosen and why, the profile used or its absence, each run with time, files, tests, passed, failed and skipped, the gaps of the cases file, and what did not run.

## Self-check

- [ ] The feature landed on its capability's vertical and created no unit; every unit names its folder `features/<c>/` with the same capability name, or the repository's own name for it.
- [ ] The tree lists every file the feature creates or changes, each with `new` or `changed` and its tasks; a child feature's cut has only its tasks' files.
- [ ] A client calls only routes that exist or that the plan creates first; no payload type is written in a client.
- [ ] Each folder holds one role; the door is `export *` only, of what the outside imports; nothing outside reaches inside a feature folder but through its door.
- [ ] Code that runs on one side only is named as the stack wants and never imported from the other side.
- [ ] No word written in a view; no rule in an entry or in data.
- [ ] Each layer created has its test; each criterion has a scenario; each unproven one is a gap with an owner.
- [ ] With a profile, its own self-check passed too.
