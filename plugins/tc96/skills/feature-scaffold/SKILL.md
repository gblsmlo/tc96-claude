---
name: feature-scaffold
description: 'Plans and creates a feature as one folders-and-files tree that follows the repo''s structure, then scaffolds it with tests. Not for capability choice, a new capability''s units or app layout (feature-architecture).'
tags:
  - skill
  - architecture
  - scaffold
docs:
  - ../../docs/architecture/feature-architecture.md
rules:
  - ARCH-APP
---

# feature-scaffold

Plans and creates one feature so that it already follows the structure (Feature Architecture § 2, § 3, § 8 and § 9). The target repository's own `AGENTS.md` and `docs/ARCHITECTURE.md` win where they differ. A feature lands on its capability's vertical and creates no unit of its own: the contract, rules and use-cases in the domain, the store and the migration in infra, the entry adapters in the server app, the screens in each client app, each under `features/<c>/` with the same capability name in every app. Inside each unit the files are cut by role, not by kind of file, and the outside reaches a feature folder only through its door.

```
entry (route, page, handler, job, command) ─► door (index.ts) ─► view · logic · words · config
                                                             └► data (reads and writes, through the unit's one client) ─► next unit of the vertical
```

## References

| File | Holds | Read at |
| --- | --- | --- |
| [Feature Architecture](../../docs/architecture/feature-architecture.md) § 2, § 3, § 8, § 9 | capability and feature, verticality, the app scale, a feature end to end | steps 1 to 3 |
| [tanstack-start/profile.md](references/tanstack-start/profile.md) | the profile of a TanStack Start client app: layers, templates, tests, probe | steps 2 to 6, when a unit matches its markers |
| [tanstack-start/layers.md](references/tanstack-start/layers.md) | what each part of a client feature can be, the data flow, the folders, the barrel | step 2 |
| [tanstack-start/templates.md](references/tanstack-start/templates.md) | the index of the templates of each layer | step 4 |
| [tanstack-start/errors.md](references/tanstack-start/errors.md) | how a failure travels from the api to the screen | step 4, when the feature reads or writes through the api |
| `scripts/probe-tanstack-start.sh` | the structure check and the drift probe of the profile | steps 0 and 6 |
| project `docs/foundations/` and `docs/stack/` | the rules in force for the prefixes in `rules:`; the plugin note is the fallback | before the first step |

## When this skill stops or hands over

| Case | Do |
| --- | --- |
| A question only ("what goes in `lib/`?") | Answer from the roles of step 2 or the profile; write nothing. |
| Is this a capability? which package owns it? | `feature-architecture`, from §§ 2, 3 and 7 of the note. |
| A unit of the capability's vertical is missing (no `core/<c>`, no `features/<c>/` in an app) | `feature-architecture`, create mode; this skill resumes once the unit exists. |
| Where a piece goes in an app, outside its features | `feature-architecture`, from § 8 of the note. |
| Which folder name the repository uses for a role (`lib/` or `api/`, `routes/` or `pages/`) | § 17 of the note, "Where the trees disagree"; the repository's own choice wins. |
| Placement inside a React feature folder | This skill, step 2, by the `REACT-ARCH-*` rules of [React feature folder](../../docs/react/react-feature-folder.md). |
| The api route, its schema, `type App` | `elysia-build`, `elysia-schema`, `elysia-eden`. |
| The domain's files, the store, the migration | `drizzle-schema`, `drizzle-*`. |
| The component or hook once it exists | `react-developer`, `react-hook`, `react-form`, `tanstack-form`. |
| The test-case tree beyond this feature's file | `test-management`. |
| The browser journey | `playwright-build`. |
| No profile fits the app | Plan and create from the repository's own documents and its closest existing feature of the same kind; invent nothing the repository does not already do. |
| The project's doc for a prefix in `rules:` has another major version, or lists the rule in `local-changes` | Follow the project and report the difference. |

## Steps

### 0. Read the target

Read the repository's `AGENTS.md`, `docs/ARCHITECTURE.md` (or `ARCHITECT.md`) and, for each unit the feature touches, one existing feature end to end. For each unit, check the markers of the table below: a unit that matches a profile follows it from step 2 on; the others follow the core. The repository wins over this skill and over a profile.

A profile fills the steps below for one kind of app: its layers, its templates, its tests and its probe.

| Profile | The app it fits | Markers | Read |
| --- | --- | --- | --- |
| TanStack Start client | a client app of a repository born from tc96-mono | `@tanstack/react-start` in the app's `package.json`, `src/routes/` | [tanstack-start/profile.md](references/tanstack-start/profile.md) |

### 1. Gather the input

Ask once, as one list, only for what the code and the plan cannot tell:

1. The capability's folder name (plural, `invoices`), its singular (`invoice`) and its title in the product's language.
2. The units it touches, from the vertical: the domain package, infra, the server app, each client app.
3. What each unit gains: the contract shapes, the api routes, the screens. **A client never invents a payload**: when the route it calls does not exist, the server app and the domain come first in the plan.
4. The permission resource, when the feature has one.

### 2. Pick the shape and the layers

The shape says which layers each unit needs. In a client app:

| Shape | When |
| --- | --- |
| **List and detail** | a collection and one item |
| **Detail and edit** | one item reached from elsewhere, edited in place |
| **Action only** | a verb with no screen of its own (sign-out) |
| **Guard or session** | access decided before the screen |

A unit with no screen (the domain, infra, the server app) takes the layers its part of the vertical needs: § 8.1 and § 9 of the note list them (`<c>.contract.ts`, `<c>.rules.ts`, `<c>.use-cases.ts`, the store, the migration, `<c>.routes.ts`, `<c>.refusals.ts`).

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

### 3. Write the folders-and-files tree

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

### 4. Write the files

Only when scaffolding. With a profile, copy its templates in its order. Without one, copy the shape of the closest existing feature of the same kind, renamed, and keep its conventions (file suffixes, test helpers, the barrel). Order, so the typecheck guides each step: the domain's contract, then infra, then the server app's entry adapters, then each client: data, words, logic, view, door, entry.

### 5. Write the tests and the cases

Each layer created has its test, in the place the repository keeps tests for that unit: data with each answer and refusal, logic with both sides of each limit, view with each state, entry with the repository's route test when it has one, and what only a browser runs in the journey. Then `test-cases/<area>/<c>.md` from the repository's template: one scenario per acceptance criterion with its proof, the gaps with who decides (`test-management`).

### 6. Verify, then report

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
