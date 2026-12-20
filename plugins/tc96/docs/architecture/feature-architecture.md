---
title: Feature Architecture
aliases:
  - Arquitetura por funcionalidade
  - Capability architecture
  - Vertical architecture
tags:
  - architecture
  - monorepo
  - typescript
description: "How a TypeScript monorepo is cut by business capability: capability, feature, vertical, layers, boundaries, the two scales, normative ARCH-* and ARCH-APP-* rules, enforcement, the skill contract, the lineage of the idea and the map of every documented folder tree."
defines: [ARCH, ARCH-APP]
---
# Feature Architecture

## Contents

- [1. What architecture decides](#1-what-architecture-decides)
- [2. Capability and feature](#2-capability-and-feature)
- [3. Verticality](#3-verticality)
- [4. Layers](#4-layers)
- [5. Boundaries](#5-boundaries)
- [6. Two scales, one pattern](#6-two-scales-one-pattern)
- [7. The monorepo scale](#7-the-monorepo-scale)
- [8. The app scale](#8-the-app-scale)
- [9. A feature, end to end](#9-a-feature-end-to-end)
- [10. One capability reaching another](#10-one-capability-reaching-another)
- [11. Normative rules (`ARCH-*`, `ARCH-APP-*`)](#11-normative-rules-arch--arch-app-)
- [12. Antipatterns](#12-antipatterns)
- [13. Enforcement](#13-enforcement)
- [14. When not to use it](#14-when-not-to-use-it)
- [15. Skill contract](#15-skill-contract)
- [16. Lineage](#16-lineage)
- [17. The documented folder trees](#17-the-documented-folder-trees)
- [References](#references)

This note decides **how a TypeScript monorepo is cut by business capability**: what a capability and a feature are, what a vertical is, which layers live inside it, where each boundary sits, and how the same pattern repeats inside each app. It is normative: rules carry `ARCH-*` and `ARCH-APP-*` IDs.

**What it does not repeat.** Each neighbor owns its rules, and this note cites them by ID:

| Question | Owner |
| --- | --- |
| the concrete node and edge map an architect draws a request on | [Feature Architecture Mental Model](feature-architecture-mental-model.md) |
| workspaces, extraction evidence, app-to-app imports, lateral fan-in, CI guards (`MONO-*`) | Monorepo com Bun |
| how code inside a React client's capability folder is exposed and imported: barrel, aliases, sibling imports, the route that composes (`REACT-ARCH-*`) | [React feature folder](../react/react-feature-folder.md) |
| why these choices were made and where they depart from their sources | Arquitetura por capacidade: decisões e divergências |
| what crosses the server boundary and who owns each decision (`BFF-*`) | Fronteira do BFF |
| what flows through the layers: the contract, refusals, idempotency key, version, reconcile (`DF-*`) | [Data Flow](../data-flow/README.md) |

---

## 1. What architecture decides

Architecture is the set of decisions about **how the system is divided into parts, what each part shows the others, and which way each part depends on the others**. What makes a decision architectural is its cost of reversal: once code builds on it, changing it touches everything that builds on it.

In a repository, those decisions are visible as three things you can check with a command:

| Thing | Is | In TypeScript |
| --- | --- | --- |
| **Unit** | a part with a name and an owner | an app, a workspace package, a folder with an `index.ts` |
| **Edge** | one unit depending on another | an `import` (and `import type`, which is erased at build) |
| **Door** | what a unit lets the others import | the `exports` field of a `package.json`, a folder's `index.ts` |

Everything else (the name of a variable, which Hook, how a query is written) is design inside a unit. It matters, but it can change without touching another unit. This note only decides units, edges and doors.

The organizing question is **what the parts are cut by**. Two answers exist: by technical role (`controllers/`, `services/`, `repositories/`, `components/`) or by business capability (`contracts/`, `billing/`). This note adopts the second, for the reason in § 3.

---

## 2. Capability and feature

The two words are the vocabulary of the whole note. Confusing them is the most expensive mistake in this architecture, because one of them makes units and the other never does.

| Term | Means | Lifetime | In the code |
| --- | --- | --- | --- |
| **Capability** (capacidade de negócio) | a permanent area of what the business does, independent of how: "manage contracts", "charge a client", "who may do what" | never closes | one **vertical**: a domain package, a module in each server app, a feature folder in each client app that serves it, all with the same key |
| **Feature** (funcionalidade de negócio) | a shippable change in what one capability does for someone, with a benefit and a "done when": "an admin cancels a contract, giving a reason" | closes when it ships | **no unit of its own**: it adds files, exports, entry points and screens inside its capability's vertical |
| **Domain** | the capability's rules written as code | lives with the capability | `packages/core/<c>`: contract, use-cases, rules, refusals, gateways |
| **Vertical** (slice) | every unit that serves one capability, one per layer | lives with the capability | the units that share the key `<c>` (§ 3) |

### Is it a capability?

Four questions, each answered yes:

1. **Is it a noun the business uses**, with no screen and no technology in its name? `contracts`, `billing`, `rbac` — not `dashboard`, `contract-table`, `pdf-export`.
2. **Does it own data no other capability writes?**
3. **Does it have rules of its own**, such as refusals the product enforces ("a closed contract cannot be cancelled")?
4. **Would it survive a redesign of every screen?**

A sub-area that shares data and rules with a larger one is part of it: contract attachments belong to `contracts`. A capability is coarse: a typical SaaS has a few product capabilities plus the platform ones every product shares (the catalog in [capabilities.md](../boards/capabilities.md)). A new capability is a decision for the person who owns the product, never a folder an agent creates on the spot (`ARCH-03`).

### Is it a feature?

1. It fits in one sentence: **who** can do **what**, and how we know it is **done**.
2. It belongs to exactly one capability: the one whose **contract or rules change**. When it crosses capabilities, that one owns it; the others change only what the owner needs from their public surface (§ 10).
3. It closes when it ships. Its trace is the issue and the pull request, not a folder.

### The `features/` folder holds capabilities

The literature calls this style "feature-based", and React projects name the folder `features/`. **Each folder inside it is a capability, not a feature.** `apps/admin/src/features/contracts/` is the client side of the `contracts` capability; it never closes. A business feature appears in file names (`cancel-contract-dialog.tsx`), use-case names (`cancelContract`), route paths (`POST /contracts/:id/cancel`) and the pull request, never as a folder (`ARCH-02`). A folder per feature (`features/cancel-contract/`, `features/st-67/`) organizes code by delivery history: it never closes, and the next feature on the same data has no obvious home.

---

## 3. Verticality

Group by technical role and every feature becomes a sweep:

```
horizontal (by role)                     vertical (by capability)

controllers/  contracts, billing, rbac   contracts/   route · use-case · rules · store · screen
services/     contracts, billing, rbac   billing/     route · use-case · rules · store · screen
repositories/ contracts, billing, rbac   rbac/        route · use-case · rules · store · screen
components/   contracts, billing, rbac
```

On the left, "cancel a contract" touches four folders, none called contracts. Nothing stops `services/billing` from reading the contracts table, nobody knows what can be deleted when a capability dies, and the boundary of the business exists nowhere in the code. The cause is a mismatch: **files are grouped by type but change by capability.** Things that change for the same reason should live together, which is cohesion applied to directories (Bogard: couple tightly inside a slice, loosely between slices).

### A vertical is a column of units, not one folder

A vertical is not a single package that holds a capability's route, rules, store and screen. Its parts have different dependencies and run in different places: the rules must run without a database, the store must never reach the browser, the screen must never reach the database. So the vertical is **cut into one unit per layer, and the units share a key**:

```
                 contracts                       billing                       rbac
entry   apps/api/src/features/contracts    apps/api/src/features/billing    apps/api/src/features/rbac
        apps/admin/src/features/contracts apps/admin/src/features/billing apps/admin/src/features/rbac
domain  packages/core/contracts           packages/core/billing           packages/core/rbac
infra   packages/infra/database/src/contracts  …/src/billing              …/src/rbac
```

A **column** is a vertical; a **row** is a layer. A feature is a change confined to **one column**, crossing as many rows as it needs. The vertical holds together by its key and by the rules of § 11, not by a folder. That is why `ARCH-01` asks for the same key in every unit: a key that differs between `core/contract` and `features/contracts` breaks the only thing that ties the column together.

---

## 4. Layers

Layers are the technical roles **inside** each vertical. Verticality does not remove them; it stops them from being the top-level cut.

| Layer | Holds | Monorepo unit | Depends on |
| --- | --- | --- | --- |
| **Entry** | what receives the outside world: HTTP routes, jobs, webhooks, screens | `apps/*` | domain, generic; infra only in the composition root |
| **Domain** | what the business decides: contract, use-cases, rules, refusals, gateways (ports) | `packages/core/<c>` | the shared kernel, generic packages, its schema library. **Nothing technical** |
| **Infra** | how the domain reaches the world: stores (database), provider clients (SDKs) | `packages/infra/*` | domain (to implement its gateways), its driver or SDK |
| **Generic** | what knows no capability: helpers, UI kit, env builder, product text | `packages/helpers`, `ui`, `env`, `vocabulary` | each other at most |
| **Composition** | the one place that knows which store fills which gateway | `apps/api/src/app.ts` (one per server app) | domain and infra |

```
   entry (apps) ─────────►  domain (core/<c>)  ◄───────── infra (adapters)
        │                        │                           │
        └──────────────────────► generic (helpers, ui, env, vocabulary) ◄┘

   composition root, inside each server app: the only file that sees domain and infra together
```

This is ports and adapters (Garrido de Paz): the domain declares the ports it needs (a gateway is an interface), infra implements them, and the entry adapters call the domain. **The ports belong to the domain**, so infra depends on the domain and never the other way around (`ARCH-05`). The domain can then be tested with an in-memory gateway, and the database can change without touching a rule.

Apps sit at the end of the package graph: nothing imports an app, except a client's type-only import of the API's `type App`, which Eden needs (`MONO-02`, `MONO-03`).

---

## 5. Boundaries

A boundary is where a unit stops. Five kinds exist, and each one has a legal way across:

| Boundary | Between | Crossed by | Never by |
| --- | --- | --- | --- |
| **Capability** | two verticals | a port the consumer declares and the composition root fills; a type or use-case the owner exports | the owner's tables, store or internal files; a write to the owner's data (`ARCH-06`, `ARCH-07`) |
| **Layer** | entry, domain, infra, generic | the direction of § 4 | an arrow backwards (`ARCH-04`, `ARCH-09`) |
| **App** | two apps | `import type { App }` from the API | any runtime import (`MONO-03`, `ARCH-APP-07`) |
| **Process** | server-side workspaces and the browser | types, the values of an isomorphic contract, and HTTP at runtime | infra, secrets, server runtime code (`ARCH-12`) |
| **Door** | inside and outside of any unit | the `exports` field, the `index.ts` | a deep path, a relative path across workspaces (`ARCH-08`) |

**Lateral edges are allowed and counted.** One capability may depend on another through its door, as one React feature may import another's barrel. The edge is visible and cheap to undo, but a graph of siblings can become a tangle, so the number of consumers is counted: at the **third** distinct consumer, the shared piece moves to the shared kernel (`core/shared`) or its own package and the direct edges are cut. The rule belongs to `MONO-12`; `ARCH-13` says what the shared kernel may hold.

---

## 6. Two scales, one pattern

The same pattern repeats at two granularities. A rule learned at one scale reads the same at the other:

| | Monorepo scale | App scale |
| --- | --- | --- |
| Unit | a workspace (app or package) | a folder under `src/` |
| Door | `package.json` `exports` | `index.ts` |
| Capability unit | `packages/core/<c>`, the store folder `infra/database/src/<c>`, a feature folder in each app | `features/<c>/` in every app, server or client |
| Generic layer | `helpers`, `ui`, `env`, `vocabulary` | `http/` in a server app; `layouts/`, `components/`, `hooks/`, `config/` in a client app |
| Direction | entry → domain ← infra; everything → generic | server: `app.ts` → `features/` → `http/`; client: router files → `features/` (pages) → `layouts/` and the generic layer |
| Lateral edge | capability → capability through `exports`, counted (`MONO-12`) | feature folder → feature folder through `index.ts`, counted (`REACT-ARCH-08`) |
| Enforcement | declared dependencies, `bun lint` zones per workspace path (§ 13) | `bun lint` zones per folder, or Sheriff modules (§ 13) |
| Skill | `feature-architecture` (create or audit the tree) | `feature-scaffold` (one feature inside a capability) |

---

## 7. The monorepo scale

### The tree

```
acme/
├── package.json                 workspaces, root scripts, overrides
├── biome.json                   lint, format and the boundary overrides (§ 13)
├── apps/
│   ├── api/                     server: entry adapters + composition; exports type App
│   ├── worker/                  server: jobs, when they need their own process
│   ├── admin/                   client: back-office screens
│   └── web/                     client: customer-facing screens
└── packages/
    ├── core/
    │   ├── shared/              shared kernel: ids, money, Result
    │   ├── contracts/           capability
    │   └── billing/             capability
    ├── infra/
    │   ├── database/            tables, migrations, one store folder per capability
    │   └── stripe/              provider client
    ├── env/                     the env builder; each app reads its own env
    ├── helpers/                 pure functions, no domain, no I/O
    ├── vocabulary/              product text and locale
    └── ui/                      visual components, no domain
```

`apps/` is what deploys; `packages/` is what is consumed (`MONO-01` § 2).

### Workspace types

| Type | Path | Holds | May import | Door |
| --- | --- | --- | --- | --- |
| Capability | `packages/core/<c>` | contract, use-cases, rules, refusals, gateways | `core/shared`, generic, its schema library; another capability's door (counted) | `.`, `./contract`, `./gateways` |
| Shared kernel | `packages/core/shared` | values several capabilities share | generic, its schema library | `.` |
| Store | `packages/infra/database` | tables, migrations, `src/<c>/<c>.store.ts` | capability gateways and types, the ORM | one factory per store, the database client |
| Provider | `packages/infra/<provider>` | the SDK client and its error translation | capability gateways and types, the SDK | the client factory |
| Generic | `packages/helpers`, `ui`, `env`, `vocabulary` | what knows no capability | each other at most | `.` |
| Server app | `apps/api`, `apps/worker` | entry adapters, composition, env | everything above | `./app` (`type App` only) on the API; nothing on a worker |
| Client app | `apps/admin`, `apps/web` | screens, client calls, form schemas | generic; `type App`, type-only; the contract, as types or as the values of its isomorphic entry | nothing |

Package names follow the repository's convention (`@acme/core-contracts`, `@acme/contracts`); what matters is one name per workspace and the capability key in its path.

### A capability package

```
packages/core/contracts/
├── package.json
└── src/
    ├── contracts.contract.ts     what a caller may send and see (Zod, by hand)
    ├── contracts.use-cases.ts    one function per thing the capability does
    ├── contracts.rules.ts        pure business rules
    ├── contracts.refusals.ts     a business "no" as a typed value, no HTTP
    ├── contracts.gateways.ts     the ports: interfaces infra implements
    ├── contracts.rules.test.ts   colocated
    └── index.ts                  the "." door
```

```json
{
  "name": "@acme/core-contracts",
  "type": "module",
  "exports": {
    ".": "./src/index.ts",
    "./contract": "./src/contracts.contract.ts",
    "./gateways": "./src/contracts.gateways.ts"
  },
  "scripts": { "typecheck": "tsc --noEmit", "test": "bun test" },
  "dependencies": { "@acme/core-shared": "workspace:*", "zod": "catalog:" }
}
```

The file name repeats the key (`contracts.rules.ts`, not `rules.ts`) because files are found by search, not by browsing. Three doors, not one, because their consumers differ: the server app needs the use-cases (`.`), every caller needs the contract (`./contract`), and only infra needs the gateways (`./gateways`).

### Grow, create or split

| Situation | Move |
| --- | --- |
| The feature's nouns already belong to a capability | **grow** it: add files and exports inside its vertical |
| The four questions of § 2 all say yes and nothing existing owns it | **create** it, after the person agrees: the capability package, its store folder, a module in each server app that serves it, a feature folder in each client that serves it, all in one step |
| A capability's rules form two groups that never call each other, and its data splits cleanly | **split** it, one staged step per pull request, green before the next (`MONO-10`) |
| Two capabilities always change together | they are one capability drawn twice: **merge** them, staged the same way |

---

## 8. The app scale

An app is a **thin adapter** for its runtime: it receives the outside world, composes, and presents. The decisions the product enforces on its data live in the domain (`ARCH-APP-01`). Inside the app, code is grouped by capability, with the same keys as the domain, plus one generic layer (`ARCH-APP-02`). Every app names its capability folder the same way, `features/<c>/`, server or client: one vocabulary across the apps, so a capability is found under the same path wherever it is served.

### 8.1 Server app (`apps/api`, `apps/worker`)

```
apps/api/
├── package.json                 exports: { "./app": "./src/app.ts" }
└── src/
    ├── index.ts                 listen; nothing else
    ├── app.ts                   composition root; exports type App
    ├── env.ts                   the one env read of this app
    ├── http/                    generic: problem format, CORS, auth context, tracing
    │   └── problem/
    └── features/
        └── contracts/           = packages/core/contracts
            ├── contracts.routes.ts       HTTP entry adapter
            ├── contracts.jobs.ts         job entry adapter, when the capability has jobs
            ├── contracts.webhooks.ts     webhook entry adapter, when it has webhooks
            ├── contracts.refusals.ts     refusal → problem, with its status
            ├── contracts.routes.test.ts
            └── index.ts
```

| Part | Does | Never does |
| --- | --- | --- |
| `features/<c>/` | validates input with the contract, calls a use-case, maps a refusal to a problem | queries the database, imports an ORM, an SDK or infra (`ARCH-APP-03`) |
| `app.ts` | builds every store and provider client, builds every use-case from them, mounts each feature's module | holds a route or a rule (`ARCH-APP-04`) |
| `http/` | the app's generic HTTP concerns | knows a capability (`ARCH-09`) |
| `env.ts` | reads and validates the environment once | is imported by a package (`ARCH-11`) |

All entry adapters of a capability live in its feature folder, whatever their transport, so the folder is the server side of the vertical; the framework's unit inside it (an Elysia module, a Hono router) keeps its framework's name. A worker app has the same shape with only `*.jobs.ts`. A feature folder is reached from outside only through its `index.ts`, as in a client.

### 8.2 Client app (`apps/web`, `apps/admin`)

```
apps/web/src/
├── pages/                       the router's files (`routes/` in TanStack Router): a URL, a document layout, a feature page
├── layouts/                     this app's layouts: frames that hold providers, never a capability
│   ├── app-layout.astro         the document: <html>, head, body
│   ├── workspace-layout.tsx     the frame of the signed-in screens; provides the workspace store by context
│   └── workspace-store.ts       createWorkspaceStore (zustand): one store per mounted layout
├── features/
│   ├── core/                    app-wide capability: the API client, session, shell pieces, once a third feature needs them
│   └── tasks/                   = packages/core/tasks
│       ├── pages/               one page per screen state, each wrapping a layout
│       │   ├── tasks-page.tsx           the list
│       │   ├── task-single-page.tsx     one item
│       │   ├── tasks-empty-page.tsx     nothing yet
│       │   └── task-error-page.tsx      the request failed
│       ├── components/          the feature's pieces of screen
│       ├── hooks/               the feature's data and interaction hooks
│       ├── lib/                 the API client and the requests, while this is the only feature that calls the API
│       └── index.ts             the door: the pages the router mounts
├── hooks/                       hooks that know no capability (`use-hydrated`)
├── config/
│   ├── constants.ts             values: page sizes, routes, limits
│   ├── vocabulary.ts            the product's words, keyed by capability and layout
│   └── <what-it-configures>.ts  any other static configuration, named by what it configures (navigation, flags)
├── components/                  components that know no capability, used by two or more features
└── env.ts                       the one env read of this app
```

| Folder | Holds | Never |
| --- | --- | --- |
| `pages/` (the router's) | one file per URL: a document layout and the feature page it mounts | state, a request, a decision (`REACT-ARCH-09`) |
| `features/<c>/pages/` | the screen of one state, named `<plural>-page` (the list), `<singular>-single-page` (one item), `<plural>-empty-page` (nothing yet), `<singular>-error-page` (the request failed); each wraps a layout and composes the feature's components, and the list and single pages pick which state to return from their hook's answer (`ARCH-APP-08`) | the frame (a header, a notice region): that is the layout's |
| `layouts/` | the frame and its providers: a layout creates its store when it mounts and hands it down by context, and anything inside reads it through a selector hook (`ARCH-APP-09`) | a capability's word, data or rule; a module-level store |
| `hooks/` | hooks that know no capability; a feature's hook stays in the feature until a second consumer (`REACT-ARCH-08`) | a request to the API |
| `config/` | static values: `constants.ts`, `vocabulary.ts` and other configuration named by what it configures (`ARCH-APP-10`) | I/O, the environment (that is `env.ts`), React |

A feature folder is born with its `index.ts` and nothing else; each subfolder opens in the same commit as the first file that belongs to it. An empty folder announces structure that does not exist, and a ready-made skeleton pushes whoever comes next to fill the holes. Before a feature opens `stores/`, check that the data is not remote: server data is cached by the query layer, not kept in a store.

A layout used by one app lives in its `src/layouts/`; at a second app it moves to the UI package (`@<scope>/ui/layouts`), where it keeps knowing no capability and no app: it takes the header and its words as props, and each app keeps in `src/layouts/` a thin layout that wraps it with its own brand and vocabulary. A document layout (the `<html>` shell: an Astro layout, a TanStack root route) is the framework's and holds no provider; the React layout inside it does.

A router with a persistent private route (TanStack Router's `_authed`) adds a **shell** there: the frame that stays while the person moves between screens (the brand, the sections read from `config/navigation.ts`, the account). The shell is a layout too (`src/layouts/<app>-shell.tsx`), knows no capability, and receives each part from the route; each page still wraps the screen layout inside it, which carries the title, the notice and the providers.

```ts
// layouts/workspace-store.ts — one store per mounted layout, never a singleton
export const createWorkspaceStore = () =>
  createStore<WorkspaceState>()((set) => ({
    notice: undefined,
    notify: (notice) => set({ notice }),
    dismiss: () => set({ notice: undefined }),
  }))

// layouts/workspace-layout.tsx — the frame, and the store by context
const WorkspaceContext = createContext<WorkspaceStore | null>(null)

export function WorkspaceLayout({ title, children }: { title: string; children: ReactNode }) {
  const [store] = useState(createWorkspaceStore)
  return (
    <WorkspaceContext.Provider value={store}>
      <Page title={title} notice={<WorkspaceNotice />}>{children}</Page>
    </WorkspaceContext.Provider>
  )
}

export function useWorkspace<T>(selector: (state: WorkspaceState) => T): T {
  const store = useContext(WorkspaceContext)
  if (store === null) throw new Error('useWorkspace runs only inside a WorkspaceLayout')
  return useStore(store, selector)
}

// features/tasks/pages/tasks-page.tsx — the answer picks the page
export function TasksPage() {
  const { view, reload } = useTasks()
  if (view.status === 'failed') return <TaskErrorPage failure={view.failure} onRetry={reload} />
  if (view.status === 'ready' && view.page.total === 0) return <TasksEmptyPage onCreated={reload} />
  return (
    <WorkspaceLayout title={vocabulary.tasks.title}>
      <TaskCreateForm onCreated={reload} />
      {view.status === 'ready' ? <TasksList page={view.page} /> : <p role="status">{vocabulary.tasks.loading}</p>}
    </WorkspaceLayout>
  )
}

// features/tasks/components/task-create-form.tsx — a component posts to the layout's store
const notify = useWorkspace((state) => state.notify)
notify(vocabulary.tasks.create.done)
```

What is specific to a client **inside a monorepo**:

- It calls the API through **one** typed client, `treaty<App>`, and every payload type derives from the API or the contract (`ARCH-APP-06`, `BFF-07`, `SCH-03`).
- It imports **no server runtime**: nothing from `infra`, only `type App` from the API, and from `core` only types or the values of the **isomorphic contract entry**, the one whose imports reach nothing but the schema library (`@acme/core-contracts/contract`, written in Zod by hand). Such an entry runs the same in the browser and on the server, so the client may parse a payload with it before sending it, and the server checks the same schema again (`ARCH-12`). The domain's main entry (use-cases, rules) stays type-only from a client.
- A **form** that speaks to the person (its own messages, fields the payload does not have, a step that collects part of it) writes its own schema; a form that maps one to one onto the payload may validate with the contract. Either way the server validates for the system (`BFF-05`).
- It has a feature folder only for capabilities it serves. A capability only the client knows (the shell, the API client) goes in `features/core/`.
- Inside each feature folder, barrels and imports follow `REACT-ARCH-*` ([React feature folder](../react/react-feature-folder.md)).

### 8.3 Two clients: `web` and `admin`

Two clients serve the same capabilities for different people. They never import each other (`ARCH-APP-07`). Each has its own `features/<c>/` for each capability it serves, with the same key.

What they share already lives in packages: the contract (types from `core`), the UI kit (`packages/ui`), product text (`packages/vocabulary`). Client code beyond that (query keys, a hook) is extracted to a package only with `MONO-01`'s evidence: duplication that exists and has diverged, not duplication someone predicts. Until then, each client keeps its own copy, written for its own screens.

---

## 9. A feature, end to end

Feature: **"an admin cancels an active contract, giving a reason; a closed contract cannot be cancelled."** Capability: `contracts`. It lands in one column and creates no folder:

| Node | Unit | File | Change |
| --- | --- | --- | --- |
| Contract | `core/contracts` | `contracts.contract.ts` | add `cancelContractBody`, add `cancelReason` to `contractView` |
| Rule | `core/contracts` | `contracts.rules.ts` | add `canCancel` |
| Refusal | `core/contracts` | `contracts.refusals.ts` | add `contract-not-active` |
| Gateway | `core/contracts` | `contracts.gateways.ts` | add `markCancelled` |
| Use-case | `core/contracts` | `contracts.use-cases.ts` | add `cancelContract` |
| Table, migration | `infra/database` | `schemas/contracts.ts`, `drizzle/` | add `cancel_reason`, `cancelled_at` |
| Store | `infra/database` | `src/contracts/contracts.store.ts` | implement `markCancelled` |
| Route | `apps/api` | `features/contracts/contracts.routes.ts` | add `POST /contracts/:id/cancel` |
| Refusal map | `apps/api` | `features/contracts/contracts.refusals.ts` | `contract-not-active` → 409 |
| Mutation | `apps/admin` | `features/contracts/api/contracts-mutations.ts` | add `useCancelContract` |
| Screen | `apps/admin` | `features/contracts/components/cancel-contract-dialog.tsx` | new; exported from the barrel |

### Domain: `packages/core/contracts`

```ts
// src/contracts.contract.ts — written by hand; no import of infra (ARCH-10)
import { z } from 'zod'

export const contractId = z.uuid()
export const contractStatus = z.enum(['active', 'cancelled', 'expired'])
export type ContractStatus = z.infer<typeof contractStatus>

export const cancelContractBody = z.object({
  reason: z.string().trim().min(10).max(500),
})
export type CancelContractBody = z.infer<typeof cancelContractBody>

export const contractView = z.object({
  id: contractId,
  status: contractStatus,
  cancelReason: z.string().nullable(),
})
export type ContractView = z.infer<typeof contractView>
```

```ts
// src/contracts.refusals.ts — a business "no", no HTTP status (ARCH-APP-05)
import type { ContractStatus } from './contracts.contract'

export type ContractRefusal =
  | { kind: 'contract-not-found'; contractId: string }
  | { kind: 'contract-not-active'; contractId: string; status: ContractStatus }
```

```ts
// src/contracts.rules.ts — pure: no I/O, no clock, no framework
import type { ContractRefusal } from './contracts.refusals'
import type { Contract } from './contracts.gateways'

export function canCancel(contract: Contract): ContractRefusal | null {
  if (contract.status === 'active') return null
  return { kind: 'contract-not-active', contractId: contract.id, status: contract.status }
}
```

```ts
// src/contracts.gateways.ts — the port belongs to the domain (ARCH-05)
import type { ContractStatus } from './contracts.contract'

export type Contract = {
  id: string
  status: ContractStatus
  cancelReason: string | null
}

export interface ContractsGateway {
  findById(id: string): Promise<Contract | null>
  markCancelled(id: string, reason: string, at: Date): Promise<Contract>
}
```

```ts
// src/contracts.use-cases.ts — receives its ports; never builds them
import type { Result } from '@acme/core-shared'
import type { CancelContractBody, ContractView } from './contracts.contract'
import type { ContractsGateway } from './contracts.gateways'
import type { ContractRefusal } from './contracts.refusals'
import { canCancel } from './contracts.rules'

type Deps = { contracts: ContractsGateway; clock: () => Date }

export function createContractsUseCases({ contracts, clock }: Deps) {
  return {
    async cancelContract(
      id: string,
      body: CancelContractBody,
    ): Promise<Result<ContractView, ContractRefusal>> {
      const contract = await contracts.findById(id)
      if (!contract) return { ok: false, refusal: { kind: 'contract-not-found', contractId: id } }

      const refusal = canCancel(contract)
      if (refusal) return { ok: false, refusal }

      const saved = await contracts.markCancelled(id, body.reason, clock())
      return { ok: true, value: saved }
    },
  }
}

export type ContractsUseCases = ReturnType<typeof createContractsUseCases>
```

```ts
// src/index.ts — the "." door: only re-exports
export { createContractsUseCases } from './contracts.use-cases'
export type { ContractsUseCases } from './contracts.use-cases'
export type { ContractRefusal } from './contracts.refusals'
```

### Infra: `packages/infra/database`

```ts
// src/contracts/contracts.store.ts — implements the port; reads only its own tables
import { eq } from 'drizzle-orm'
import type { Contract, ContractsGateway } from '@acme/core-contracts/gateways'
import type { Database } from '../client'
import { contracts } from '../schemas/contracts'

const toContract = (row: typeof contracts.$inferSelect): Contract => ({
  id: row.id,
  status: row.status,
  cancelReason: row.cancelReason,
})

export function createContractsStore(db: Database): ContractsGateway {
  return {
    async findById(id) {
      const [row] = await db.select().from(contracts).where(eq(contracts.id, id))
      return row ? toContract(row) : null
    },
    async markCancelled(id, reason, at) {
      const [row] = await db
        .update(contracts)
        .set({ status: 'cancelled', cancelReason: reason, cancelledAt: at })
        .where(eq(contracts.id, id))
        .returning()
      return toContract(row)
    },
  }
}
```

### Server app: `apps/api`

```ts
// src/features/contracts/contracts.refusals.ts — refusal → problem, per module
import type { ContractRefusal } from '@acme/core-contracts'
import type { Problem } from '../../http/problem'

export function toProblem(refusal: ContractRefusal): { status: 404 | 409; body: Problem } {
  switch (refusal.kind) {
    case 'contract-not-found':
      return { status: 404, body: { type: 'contract-not-found', title: 'Contract not found', status: 404 } }
    case 'contract-not-active':
      return {
        status: 409,
        body: { type: 'contract-not-active', title: 'Only an active contract can be cancelled', status: 409 },
      }
  }
}
```

```ts
// src/features/contracts/contracts.routes.ts — validates, calls the use-case, maps the refusal
import { Elysia } from 'elysia'
import { z } from 'zod'
import type { ContractsUseCases } from '@acme/core-contracts'
import { cancelContractBody, contractId, contractView } from '@acme/core-contracts/contract'
import { problemSchema } from '../../http/problem'
import { toProblem } from './contracts.refusals'

export const contractsRoutes = (contracts: ContractsUseCases) =>
  new Elysia({ prefix: '/contracts' }).post(
    '/:id/cancel',
    async ({ params, body, status }) => {
      const result = await contracts.cancelContract(params.id, body)
      if (result.ok) return result.value
      const problem = toProblem(result.refusal)
      return status(problem.status, problem.body)
    },
    {
      params: z.object({ id: contractId }),
      body: cancelContractBody,
      response: { 200: contractView, 404: problemSchema, 409: problemSchema },
    },
  )
```

```ts
// src/app.ts — the composition root: the only file that sees domain and infra (ARCH-APP-04)
import { Elysia } from 'elysia'
import { createContractsUseCases } from '@acme/core-contracts'
import { createContractsStore, createDatabase } from '@acme/infra-database'
import { env } from './env'
import { contractsRoutes } from './features/contracts'

const db = createDatabase(env.DATABASE_URL)
const contracts = createContractsUseCases({ contracts: createContractsStore(db), clock: () => new Date() })

export const app = new Elysia().use(contractsRoutes(contracts))
export type App = typeof app
```

### Client app: `apps/admin`

```ts
// src/features/core/api/api-client.ts — the one typed client (ARCH-APP-06)
import { treaty } from '@elysiajs/eden'
import type { App } from '@acme/api/app'
import { clientEnv } from '../../../client-env'

export const api = treaty<App>(clientEnv.VITE_API_URL)
```

```ts
// src/features/contracts/api/contracts-mutations.ts — the payload type from the contract (ARCH-12)
import { useMutation, useQueryClient } from '@tanstack/react-query'
import type { CancelContractBody } from '@acme/core-contracts/contract'
import { api } from '@features/core'
import { contractsKeys } from './contracts-keys'

export function useCancelContract(id: string) {
  const queryClient = useQueryClient()
  return useMutation({
    mutationFn: async (body: CancelContractBody) => {
      const { data, error } = await api.contracts({ id }).cancel.post(body)
      if (error) throw error
      return data
    },
    onSuccess: () => queryClient.invalidateQueries({ queryKey: contractsKeys.detail(id) }),
  })
}
```

The dialog validates the reason with the client's own schema in `features/contracts/forms/`, and the barrel exports `CancelContractDialog`. Nothing in `apps/admin` imports a value from `@acme/core-contracts`.

---

## 10. One capability reaching another

Feature: **"billing does not issue an invoice for a contract that is not active."** The rule is billing's (its contract changes: a new refusal), so `billing` owns the feature. It needs one fact from `contracts`. Three ways to get it, in order of preference:

**1. A port in the consumer, filled by the composition root (preferred).** Billing declares what it needs in its own words; it does not import `contracts` at all. The edge exists only in `app.ts`, which already knows everything.

```ts
// packages/core/billing/src/billing.gateways.ts
export interface ContractStatusPort {
  isActive(contractId: string): Promise<boolean>
}
```

```ts
// apps/api/src/app.ts — contracts exposes getContract(id): Result<ContractView, ContractRefusal>
const billing = createBillingUseCases({
  invoices: createInvoicesStore(db),
  contractStatus: {
    isActive: async (id) => (await contracts.getContract(id)).ok,
  },
})
```

**2. A type or use-case the owner exports (allowed, counted).** `core/billing` declares `@acme/core-contracts` as a dependency and imports from its door. This is a lateral edge: visible, reversible, and counted by `MONO-12`; at the third capability that needs it, the shared piece moves out.

**3. The owner's data or internals (forbidden).** Billing's store selects from the `contracts` table, or `core/billing` imports `@acme/core-contracts/src/contracts.rules`. The first couples billing to contracts' storage, so a migration in contracts breaks billing silently (`ARCH-07`); a write to contracts' tables is worse, because it skips contracts' rules (`ARCH-06`). The second bypasses the door (`ARCH-08`).

A read-only join for a listing that must be fast is a real tradeoff. When it is taken, the architect records it with its reason, and the store that joins says so in a comment that names the record. An unrecorded join is a finding.

---

## 11. Normative rules (`ARCH-*`, `ARCH-APP-*`)

A finding cites the ID, the file and the line. It does not paraphrase the rule. Verification `lint` means the import check of § 13: `bun lint` by default, Biome or Sheriff where the repository uses them.

### Monorepo scale (`ARCH-*`)

| ID | Rule | Severity | Verification |
| --- | --- | --- | --- |
| `ARCH-01` | Organize by capability, not by technical role: one vertical per capability, with the **same key** in every unit that serves it (`core/<c>`, the store folder, `modules/<c>`, `features/<c>`). | critical | review |
| `ARCH-02` | A feature belongs to exactly one capability, the one whose contract or rules change, and gets **no unit of its own**: it adds files, exports and entry points inside that vertical. | critical | review |
| `ARCH-03` | A capability is a business noun with its own data, rules and vocabulary (§ 2, four questions); never a screen, a table, an entity or a technical concern. A new capability is the person's decision. | high | review |
| `ARCH-04` | The domain depends on nothing technical: `core/<c>` imports only the shared kernel, generic packages and its schema library; no ORM, driver, SDK, framework, infra or app. | critical | lint (§ 13) |
| `ARCH-05` | Ports belong to the domain: a gateway is an interface declared in `core/<c>`, infra implements it, and only a composition root wires one to the other. | critical | review |
| `ARCH-06` | A capability never writes another capability's data; it calls the owner's use-case. | critical | review |
| `ARCH-07` | A capability reads another only through a public surface: a port it declares and the composition root fills (preferred), or a type or use-case the owner exports. A direct read of the owner's tables is a recorded tradeoff or a finding. | high | review |
| `ARCH-08` | Every unit has one door: a package is imported only through its `exports`, a folder only through its `index.ts`; no relative path crosses a workspace. | critical | lint (§ 13) |
| `ARCH-09` | The generic layer knows no capability: `helpers`, `ui`, `env`, `vocabulary` and a server app's `http/` import no domain, infra or app. | critical | lint (§ 13) |
| `ARCH-10` | The contract belongs to the domain: written by hand in `core/<c>`, never derived from a table; a drift test in infra proves the storage still matches it. | critical | review |
| `ARCH-11` | Only an app reads the environment; a package receives configuration as a parameter. | high | review |
| `ARCH-12` | The browser gets types, not server runtime: a client app imports nothing from infra, only `import type` from the API, and from `core` types or the values of an isomorphic contract entry (its imports reach only the schema library). A full-stack client's server-only files (`src/server/`, `*.server.ts`, a server function) are server-side and outside this rule. | critical | lint (§ 13) |
| `ARCH-13` | The shared kernel (`core/shared`) holds values and types several capabilities share (ids, money, `Result`), never a use-case or a rule that belongs to one capability; a value enters it at its third consumer (`MONO-12`). | high | review |

### App scale (`ARCH-APP-*`)

| ID | Rule | Severity | Verification |
| --- | --- | --- | --- |
| `ARCH-APP-01` | An app is a thin adapter: entry points, composition and presentation. A business rule (a decision the product enforces on its data) lives in `core`, never in an app. | critical | review |
| `ARCH-APP-02` | Inside an app, code is grouped by capability, one folder per capability key, `features/<c>/` in every app, server or client, plus one generic layer that knows no capability. | critical | review |
| `ARCH-APP-03` | A server feature folder holds the capability's entry adapters (routes, jobs, webhooks) and its refusal map; it calls use-cases and never imports storage, an ORM, an SDK or infra. | critical | lint (§ 13) |
| `ARCH-APP-04` | A server app has one composition root that builds every use-case from stores and provider clients; a module receives its use-cases as a parameter. | high | review |
| `ARCH-APP-05` | A refusal carries no HTTP: the domain returns a typed refusal, and the module's refusal map turns it into the app's one problem format with its status. | high | review |
| `ARCH-APP-06` | A client app calls the API through one typed client (`treaty<App>`), and every payload type derives from the API or the contract, never rewritten by hand. | critical | typecheck |
| `ARCH-APP-07` | Two client apps never import each other; what they share lives in a package, and client code is extracted only with `MONO-01`'s evidence. | high | review |
| `ARCH-APP-08` | A client page is the screen of one state of a capability (the list, one item, nothing yet, the request failed), lives in `features/<c>/pages/`, wraps a layout and composes the feature's components; the router's file only mounts it. | high | review |
| `ARCH-APP-09` | A layout knows no capability: it draws the frame and provides its providers by context, with a store created per mounted layout (never a module-level singleton) and read through a selector hook. An app's layout lives in `src/layouts/`; a layout of two apps, in the UI package. | high | review |
| `ARCH-APP-10` | A client's `config/` holds static values only: constants, the product's vocabulary, and other configuration named by what it configures; no I/O, no environment, no React. Screens read their words from the vocabulary, never inline. | medium | review |

### Owned elsewhere, applied here

| Concern | Rule | Owner |
| --- | --- | --- |
| packages never import apps | `MONO-02` | Monorepo com Bun |
| app to app only as `type App` | `MONO-03` | Monorepo com Bun |
| extraction needs real duplication | `MONO-01` | Monorepo com Bun |
| every used workspace is a declared dependency; every workspace has `typecheck` in CI | `MONO-06`, `MONO-07` | Monorepo com Bun |
| lateral edges counted, extract at the third consumer | `MONO-12` | Monorepo com Bun |
| inside a client feature folder: barrel, deep import, generic layer, route composes | `REACT-ARCH-02` … `-09` | React feature folder |
| business rules on the server, journey in the feature, payload types derived | `BFF-01`, `BFF-03`, `BFF-07` | Fronteira do BFF |

---

## 12. Antipatterns

| Antipattern | Symptom | Rule | Fix |
| --- | --- | --- | --- |
| Capability per screen | `core/dashboard`, `features/home` with rules inside | `ARCH-03` | the rules go to the capability that owns the data; the screen composes |
| Folder per feature | `features/cancel-contract/`, `features/st-67/` | `ARCH-02` | move the files into the capability's vertical, named after what they do |
| Horizontal packages | `packages/services`, `packages/repositories`, `packages/types` holding domain | `ARCH-01` | one capability package per capability; types go with the capability |
| Dumping-ground kernel | `core/shared` or `packages/common` with use-cases of one capability | `ARCH-13` | move each piece back to its capability; keep only shared values |
| Domain with a database | `drizzle-orm` imported in `core/<c>` "to save a mapper" | `ARCH-04` | a gateway in core, a store in infra |
| Contract from the table | `createSelectSchema(contracts)` exported as the API contract | `ARCH-10` | hand-written Zod in core; a drift test in infra |
| Route with a query | `db.select()` inside a server's `features/<c>/` | `ARCH-APP-03` | a use-case behind a gateway; the feature's module calls it |
| Two composition roots | features call `createContractsUseCases(...)` themselves | `ARCH-APP-04` | build once in `app.ts`, pass the use-cases in |
| Skeleton feature | a new `features/<c>/` with seven empty subfolders | `ARCH-APP-02` | open a subfolder with its first file |
| A store holding an API answer | `stores/` keeps what the server returned, with hand-written refresh | `ARCH-APP-09` | the query layer caches server data; a store holds client state only |
| A page that is its own frame | `tasks-page.tsx` draws the header and the notice region, and `task-single-page.tsx` draws them again | `ARCH-APP-08`, `ARCH-APP-09` | the frame goes to a layout in `src/layouts/`; each page wraps it |
| A layout that knows a capability | `workspace-layout.tsx` imports `@features/tasks` to show a count | `ARCH-APP-09` | the page passes what the frame shows, as a prop or a slot |
| A global store for a layout | `export const useWorkspace = create(...)` at module level | `ARCH-APP-09` | create the store when the layout mounts, hand it down by context |
| Copy written in a component | `<h1>Tarefas</h1>` in a page | `ARCH-APP-10` | the word lives in `config/vocabulary.ts`; the page reads it |
| HTTP in the domain | a refusal with `status: 409`, a domain that throws `NotFoundError` from the framework | `ARCH-APP-05` | a typed refusal; the module maps it |
| Server code in the bundle | a client imports `createContractsUseCases` (a value) from the domain's main entry, or a contract entry that imports the ORM | `ARCH-12` | `import type`; values only from an isomorphic contract entry, written in the schema library by hand |
| Second API client | `treaty<App>(...)` in two files, or a `fetch` beside it | `ARCH-APP-06` | one instance in `features/core/api/` |
| Cross-capability write | billing's store updates the `contracts` table | `ARCH-06` | call the contracts use-case through a port |
| Env in a package | `process.env.STRIPE_KEY` in `infra/stripe` | `ARCH-11` | the app reads it and passes it to the client factory |

---

## 13. Enforcement

A boundary nobody verifies is a convention, and a convention fails at scale. Two layers of verification, each catching what the previous misses:

1. **Declared dependencies.** A workspace can only import what its `package.json` declares (`MONO-06`). A domain package that does not declare `drizzle-orm` cannot import it without someone noticing in review.
2. **An import check per path.** It fails the build on an arrow pointing the wrong way.

The default toolchain is Bun's own: `bun lint` for the per-path import rules, `bun test` for what a lint rule cannot express, `bun check` for the types. Biome and Sheriff are alternatives for a repository that already uses them. Whatever the tool, the thing to check is that it runs in the CI gate and fails on a planted case (`MONO-11`).

| Tool | Role | Scale | Status here |
| --- | --- | --- | --- |
| `bun lint` with `import/no-restricted-paths` zones | **default**: one zone per arrow that must not exist | monorepo and app | verified, Bun 1.5.0 |
| `bun test` over the imports | **complement**: rules a zone cannot express (a type-only exception, counting consumers) | monorepo and app | verified, Bun 1.5.0 |
| Biome `noRestrictedImports` overrides | **alternative** to `bun lint`, for a repository on Biome | monorepo and app | verified, Biome 2.5.14 |
| Sheriff `sheriff verify` | **alternative** at the app scale: modules with an `index.ts` door and tag rules between them | inside one app | verified, `@sheriff-arch/sheriff-core` on Bun 1.5.0 |

**Bun version.** "Bun 1.5.0" in this section is the build `1.5.0-canary.1+3786cb60a`, a canary. Bun's documentation does not say whether `bun lint` and `bun fmt` are stable, and their rule names and config keys may still change. Pin the Bun version the CI gate installs, and when upgrading it, rerun one planted case per zone before trusting a green run (`MONO-11`). A repository that needs a stable linter today takes Biome, the alternative below.

### `bun lint` at the monorepo root (default)

One `bunfig.toml` at the root. `bunfig.toml` has no per-path overrides, so each boundary is a **zone** of `import/no-restricted-paths`: the files of `target` may not import what resolves under `from`. A zone follows workspace packages to their folder, so `@acme/infra-database` is caught by `from = "./packages/infra"`; a technical package is caught by its folder under `node_modules`.

```toml
[lint.rules]
"import/no-relative-packages" = "error"
"import/no-cycle" = "error"
"import/no-restricted-paths" = ["error", { zones = [
  { target = "./packages/core", from = ["./packages/infra", "./apps", "./node_modules/drizzle-orm"], message = "ARCH-04: the domain depends on nothing technical." },
  { target = "./apps/api/src/features", from = ["./packages/infra", "./node_modules/drizzle-orm"], message = "ARCH-APP-03: a module calls use-cases." },
  { target = ["./apps/admin", "./apps/web"], from = ["./packages/infra", "./node_modules/drizzle-orm"], message = "ARCH-12: the browser never receives infra." },
  { target = "./apps/admin", from = "./apps/web", message = "ARCH-APP-07: a client never imports another client." },
  { target = "./apps/web", from = "./apps/admin", message = "ARCH-APP-07: a client never imports another client." },
  { target = ["./packages/helpers", "./apps/api/src/http"], from = ["./packages/core", "./packages/infra", "./apps/api/src/features"], message = "ARCH-09: the generic layer knows no capability." },
] }]
```

`import/no-relative-packages` enforces the workspace half of `ARCH-08` (no relative path across workspaces); `import/no-cycle` replaces Biome's `noImportCycles`. Extend each `from` list with the SDKs and drivers the repository uses (`./node_modules/postgres`, `./node_modules/elysia`). Run `bun lint` without `--fix` to verify.

**Verified** with Bun **1.5.0** on a fixture shaped like § 7: with the clean files, no error; with one planted import per zone (`drizzle-orm` in `core`, infra in a server feature, infra in a client, a client importing a client, `http/` importing a feature, a helper importing a capability), each zone reports its own message.

Two limits seen in the same run:

- A zone only sees imports that **resolve**. A workspace package imported without being declared in `package.json` resolves to nothing and passes silently, so `MONO-06` (declared dependencies) is the first layer, not an optional one.
- A zone does not tell `import type` from a value import, so `import type { App } from '@acme/api'` stays allowed only because no zone forbids `apps/api` to a client. A rule that must allow types while forbidding values goes in the Bun test below.

### Alternative: Biome at the monorepo root

One `biome.json` at the root, one override per workspace type. Only the **first** matching override applies, so the `includes` below never overlap; a rule declared inside an override replaces the top-level one for those files, it does not merge with it.

```json
{
  "$schema": "https://biomejs.dev/schemas/latest/schema.json",
  "linter": {
    "rules": {
      "suspicious": { "noImportCycles": "error" }
    }
  },
  "overrides": [
    {
      "includes": ["packages/core/**"],
      "linter": {
        "rules": {
          "style": {
            "noRestrictedImports": {
              "level": "error",
              "options": {
                "patterns": [
                  {
                    "group": ["drizzle-orm", "drizzle-orm/**", "drizzle-zod", "postgres", "pg", "elysia", "@elysiajs/**", "react", "@tanstack/**"],
                    "message": "ARCH-04: the domain depends on nothing technical. Declare a gateway and implement it in infra."
                  },
                  {
                    "group": ["@acme/infra-*", "@acme/infra-*/**", "@acme/api", "@acme/api/**", "@acme/admin", "@acme/web"],
                    "message": "ARCH-04: the domain never imports infra or an app."
                  }
                ]
              }
            }
          }
        }
      }
    },
    {
      "includes": ["apps/api/src/features/**"],
      "linter": {
        "rules": {
          "style": {
            "noRestrictedImports": {
              "level": "error",
              "options": {
                "patterns": [
                  {
                    "group": ["drizzle-orm", "drizzle-orm/**", "@acme/infra-*", "@acme/infra-*/**"],
                    "message": "ARCH-APP-03: a module calls use-cases. Only app.ts builds stores and clients."
                  }
                ]
              }
            }
          }
        }
      }
    },
    {
      "includes": ["apps/admin/src/**", "apps/web/src/**"],
      "linter": {
        "rules": {
          "style": {
            "noRestrictedImports": {
              "level": "error",
              "options": {
                "patterns": [
                  {
                    "group": ["@acme/infra-*", "@acme/infra-*/**", "drizzle-orm", "drizzle-orm/**"],
                    "message": "ARCH-12: the browser never receives infra."
                  },
                  {
                    "group": ["@acme/admin", "@acme/admin/**", "@acme/web", "@acme/web/**"],
                    "message": "ARCH-APP-07: a client never imports another client."
                  }
                ]
              }
            }
          }
        }
      }
    },
    {
      "includes": ["packages/helpers/**", "packages/ui/**", "packages/env/**", "packages/vocabulary/**", "apps/api/src/http/**"],
      "linter": {
        "rules": {
          "style": {
            "noRestrictedImports": {
              "level": "error",
              "options": {
                "patterns": [
                  {
                    "group": ["@acme/core-*", "@acme/core-*/**", "@acme/infra-*", "@acme/infra-*/**", "**/features/**"],
                    "message": "ARCH-09: the generic layer knows no capability. Receive it as a parameter or a slot."
                  }
                ]
              }
            }
          }
        }
      }
    }
  ]
}
```

Replace `@acme/` with the repository's scope and extend the technical list with the SDKs it uses. Run `bunx biome check .` without `--write` to verify; a command that fixes before it reports proves nothing.

**Verified** against Biome **2.5.14** on a fixture monorepo shaped like § 7: the schema is accepted, and each override fires on its planted case (`drizzle-orm` in `core`, infra in a module, infra in a client, a client importing a client, a helper importing a capability, `http/` importing a module at one and two levels up) while the clean files of § 9 pass. A relative pattern such as `../modules/**` matches only one level up; `**/modules/**` matches every level.

### Complement: Bun tests over the imports

What a zone cannot express goes in one `bun test` file in the CI gate; the same file can also carry every rule, for a repository that wants one tool. Each rule is a glob of the files it governs and the specifiers they may not import; the test fails listing every `file: specifier` found.

```ts
// tests/architecture/boundaries.test.ts
import { expect, test } from 'bun:test'
import { Glob } from 'bun'

const root = new URL('../../', import.meta.url).pathname
const specifiers = /\b(?:import|export)\s+(?:type\s+)?(?:[^'"]*?\s+from\s+)?['"]([^'"]+)['"]|\bimport\(\s*['"]([^'"]+)['"]\s*\)/g

const rules = [
  { id: 'ARCH-04', files: ['packages/core/**/*.ts'], banned: [/^drizzle-orm/, /^(postgres|pg)$/, /^elysia/, /^@elysiajs\//, /^react/, /^@tanstack\//, /^@acme\/infra-/, /^@acme\/(api|admin|web)(\/|$)/] },
  { id: 'ARCH-APP-03', files: ['apps/api/src/features/**/*.ts'], banned: [/^drizzle-orm/, /^@acme\/infra-/] },
  { id: 'ARCH-12', files: ['apps/admin/src/**/*.{ts,tsx}', 'apps/web/src/**/*.{ts,tsx}'], banned: [/^drizzle-orm/, /^@acme\/infra-/] },
  { id: 'ARCH-APP-07', files: ['apps/admin/src/**/*.{ts,tsx}', 'apps/web/src/**/*.{ts,tsx}'], banned: [/^@acme\/(admin|web)(\/|$)/] },
  { id: 'ARCH-09', files: ['packages/{helpers,ui,env,vocabulary}/**/*.{ts,tsx}', 'apps/api/src/http/**/*.ts'], banned: [/^@acme\/(core|infra)-/, /\/features\//] },
]

for (const rule of rules) {
  test(`${rule.id}: no forbidden import`, async () => {
    const found: string[] = []
    for (const pattern of rule.files) {
      for await (const file of new Glob(pattern).scan({ cwd: root })) {
        if (file.includes('node_modules')) continue
        const source = await Bun.file(root + file).text()
        for (const match of source.matchAll(specifiers)) {
          const specifier = match[1] ?? match[2]
          if (rule.banned.some((ban) => ban.test(specifier))) found.push(`${file}: ${specifier}`)
        }
      }
    }
    expect(found).toEqual([])
  })
}
```

Replace `@acme/` with the repository's scope and extend each `banned` list with the SDKs it uses, as in the Biome config. The regex reads import text, not the TypeScript graph: an `import type` of a banned package is flagged too, so a rule that must allow type-only imports checks `match[0].includes('import type')` before pushing.

**Verified** with Bun **1.5.0** on a fixture shaped like § 7: the clean files pass (5 tests), and one planted violation per rule (`drizzle-orm` in `core`, infra in a server feature, infra in a client, a client importing a client, `http/` importing a feature) turns all 5 red.

### Alternative: Sheriff inside one app

Sheriff checks one app's folders as modules: a folder with an `index.ts` is a module, an import past that file is an encapsulation violation (`ARCH-08`), and tags with `depRules` say which module may import which. It runs standalone with `sheriff verify`, needs TypeScript and a `tsconfig.json`, and no ESLint.

```ts
// sheriff.config.ts — the server app of § 8.1
import type { SheriffConfig } from '@sheriff-arch/sheriff-core'

export const config: SheriffConfig = {
  entryFile: 'apps/api/src/app.ts',
  modules: {
    'apps/api/src/features/<capability>': ['feature'],
    'apps/api/src/http': ['generic'],
  },
  depRules: {
    root: ['feature', 'generic', 'noTag'],
    feature: ['feature', 'generic', 'noTag'],
    generic: ['noTag'],
    noTag: ['feature', 'generic', 'noTag'],
  },
}
```

`feature: ['feature', …]` keeps the lateral edge allowed through the door, as § 5 says; the encapsulation check still refuses a deep path into a sibling. Every tag needs a rule of its own, and `http/` must have an `index.ts` to be a module.

**Verified** with `@sheriff-arch/sheriff-core` on Bun 1.5.0 (`bunx sheriff verify`): a deep import into a sibling feature and `http/` importing a feature were reported (one encapsulation violation, one dependency rule violation); the clean app reported "No issues found". On a monorepo, an import of another **workspace package** (`apps/admin` importing `@acme/infra-database`) was not reported: Sheriff does not replace the zones of `bun lint` at the monorepo scale.

### Inside a React client

The rules of [React feature folder](../react/react-feature-folder.md) that a path can express, in the client's own `bunfig.toml`. The aliases are those of that note, § 3.

```toml
[lint.rules]
"import/no-cycle" = "error"
"no-restricted-imports" = ["error", { patterns = [
  { group = ["@features/*/*", "@features/*/*/**"], message = "REACT-ARCH-05: import a feature through its barrel: @features/<feature>." },
  { group = ["@components/*/*", "@components/*/*/**"], message = "REACT-ARCH-05: import a shared component through its barrel." },
] }]
"import/no-restricted-paths" = ["error", { zones = [
  { target = ["./src/components", "./src/hooks", "./src/layouts", "./src/config"], from = ["./src/features", "./src/routes"], message = "REACT-ARCH-06: the generic layer knows no capability and no route." },
  { target = "./src/features", from = "./src/routes", message = "REACT-ARCH-07: a feature never imports a route." },
] }]
```

**Verified** with `bun lint` on Bun 1.5.0, on a client shaped like § 8.2: the clean tree reported nothing; four planted cases were each reported with their message: a deep import into a sibling feature (`REACT-ARCH-05`), a generic component importing a feature (`REACT-ARCH-06`), a feature importing a route (`REACT-ARCH-07`), and a feature importing its own barrel (`import/no-cycle`, `REACT-ARCH-04`). With Biome, the same patterns go in `noRestrictedImports` overrides per folder and the cycle in `noImportCycles`, as in the monorepo example above.

### Adopting it in an existing repository

Do not reorganize the whole repository in one pull request. The order below keeps it green at every step, one pull request per step; a structural move mixed with a behavior change cannot be reviewed.

1. **Aliases first.** `paths` in `tsconfig.json`, and the same aliases in the bundler and the test runner.
2. **Extract what is already generic.** Move into the generic layer only what has no capability today; generalize nothing.
3. **Move one small capability, whole.** Few dependencies, from the screen to the schema: a living example, not coverage.
4. **Add its door and fix the consumers.** The public surface becomes explicit.
5. **Turn on the cycle check, as an error.** In warning mode it is ignored.
6. **Turn on the path rules, one layer at a time.** Start with the generic layer, and run the check before assuming how many findings it has.
7. **Only then consider `features/core/`**, when a third consumer exists (`REACT-ARCH-08`).

### What a lint rule does not express

- **`ARCH-02`, `ARCH-03`:** whether a folder is a capability or a feature is a judgment about the business. A person decides.
- **`ARCH-12` for values:** a path rule (a `bun lint` zone, a Biome pattern) cannot tell `import type { X }` from `import { X }` by pattern, nor an isomorphic entry from one that reaches the ORM. Review follows the entry's imports to see whether every value comes from a schema library.
- **`ARCH-06` against `ARCH-07`:** a store that imports another capability's table may read or write it; review reads the edge and the query.
- **`ARCH-10`:** a hand-written contract that drifted from the table is caught only by the drift test.
- **`ARCH-APP-01`:** a business rule written inside an app has no import signature.
- **`REACT-ARCH-04` without a cycle:** a file nobody re-exports may import its own feature's alias without closing a cycle.
- **`REACT-ARCH-08`, `REACT-ARCH-09`:** the third consumer and a route that absorbed a journey are judgments; the bench test of React feature folder § 5 settles the second.

---

## 14. When not to use it

This structure charges discipline before it returns value. It is not worth it when:

- the product has a single capability (a landing page, a calculator, an internal form);
- the product is still discovering its shape: a boundary drawn early is drawn wrong;
- there is one app and no second consumer of anything, so there is no monorepo to cut (`MONO-01`);
- the project is mostly a design system, where the natural cut is by component;
- it is a prototype with an expiration date.

In those cases one package with flat folders is the right answer. `ARCH-01` applies from the moment a second capability exists. Without enforcement (§ 13), the layers become suggestions, and the result is worse than the flat structure: now there is the illusion of a boundary.

---

## 15. Skill contract

The order of decisions and the way to cite a finding.

### Order of decisions for new code

1. **Which capability?** Name its key. If none fits, stop: a new capability is the person's call (`ARCH-03`).
2. **Which feature?** One sentence: who does what, and how we know it is done (`ARCH-02`).
3. **Which layers?** Walk the landing table of § 9: contract, rule, refusal, gateway, use-case, table, store, route, refusal map, client call, screen. Skip the rows the feature does not touch.
4. **Which doors change?** Each new export, marked public or private, with its reason.
5. **Does it reach another capability?** Port first, door second, never data (§ 10).

### How to cite a finding

```
`ARCH-04` — packages/core/contracts/src/contracts.use-cases.ts:3
The domain imports drizzle-orm to query contracts.
Fix: declare `findById` in contracts.gateways.ts and implement it in infra/database/src/contracts/contracts.store.ts.
See Feature Architecture § 4.
```

### Invariants

1. **Capability makes units; a feature never does.**
2. **Direction before aesthetics.** An `ARCH-04`, `ARCH-09` or `ARCH-12` violation outranks any naming preference.
3. **Port before door, door before data** when one capability needs another.
4. **The model is the target.** A repository that differs is not wrong to follow: the difference is a finding with a staged change, one capability per step (`MONO-10`).
5. **A guard that does not fail is not a guard** (`MONO-11`): sabotage a rule once and watch the build go red.

### Self-check before delivering

- [ ] Every new file sits in the vertical of the feature's one capability, under its key (`ARCH-01`, `ARCH-02`)
- [ ] No new folder is named after a feature, a ticket or a screen (`ARCH-02`)
- [ ] `core/<c>` imports nothing technical (`ARCH-04`) and declares the ports it uses (`ARCH-05`)
- [ ] No import reaches past a door (`ARCH-08`) or into another capability's data (`ARCH-06`, `ARCH-07`)
- [ ] A server module calls use-cases only; `app.ts` builds them (`ARCH-APP-03`, `ARCH-APP-04`)
- [ ] A client imports types from the server side, values only from an isomorphic contract entry, and calls the API through the one Eden client (`ARCH-12`, `ARCH-APP-06`)
- [ ] The repository's typecheck and `biome check` pass

---

## 16. Lineage

This note is one answer to an old question: cut the code by what the business does, not by the kind of file. Six published ideas meet here, each at a different scale. Each row says what this note takes from it and the term it uses for it.

| Idea | Author, date | Scale | Takes from it | Term here |
| --- | --- | --- | --- | --- |
| Bounded Context | Evans (DDD); Fowler's note, 2014-01-15 | the system | a model is valid inside one boundary, with its own language; integration needs an explicit mapping | capability (§ 2), port in the consumer (§ 10) |
| Modular Monolith | Grzybek, 2019-12-02 | the deployable | one deployment unit, modules that each deliver a whole business function behind an explicit contract; independence measured by the number, strength and stability of dependencies | vertical (§ 3), door (§ 5), lateral edge counted (`MONO-12`) |
| Screaming Architecture | Martin, 2011-09-30 | the top folders | the top of the tree names the use cases, not the framework; the framework is kept at arm's length | `features/<c>/` with business keys (`ARCH-01`, `ARCH-APP-02`) |
| Package by Feature | Hauer, 2020-04-21 | the package | each feature folder holds its own entry, data access and types; deleting a feature deletes its folder; duplication before the wrong abstraction, a common package by the rule of three | the third-consumer rule (`MONO-12`, `REACT-ARCH-08`) |
| Vertical Slice Architecture | Bogard, 2018-04-19 | the request | each request is a use case; couple tightly inside a slice and loosely between slices; each slice picks its own pattern, starting from a transaction script | use-case per thing the capability does (§ 7), cohesion by capability (§ 3) |
| Presentation Domain Data Layering | Fowler, 2015-08-26 | inside a module | layers reduce the scope of attention, but at scale the top modules are domain-oriented with layers inside them; teams split by layer are an antipattern | layers inside each vertical (§ 4) |
| Feature-Sliced Design | FSD community, docs v2.1 | a front-end app | layers → slices by business domain → segments by technical purpose; a module imports only from layers below; slices of one layer never import each other | the client app (§ 8.2), `REACT-ARCH-*` |

**Where this note departs from them.**

- **A slice here is a capability, not a request.** Bogard's slice is one request; here the request is a use-case inside the capability's vertical, and the folder is the capability (`ARCH-02`). The request-level slice reappears as file names (`cancel-contract-dialog.tsx`, `cancelContract`).
- **Siblings may import each other, counted.** FSD forbids imports between slices of one layer. Here a lateral edge through the door is allowed and counted, and the shared piece moves out at the third consumer (§ 5).
- **The vertical spans workspaces.** Package by Feature and FSD live inside one app. Here a capability is a column of units across `core`, `infra` and each app, held together by one key (§ 3).

---

## 17. The documented folder trees

Every folder tree the plugin documents, which one governs which scale, and where they disagree. An audit compares a repository with the governing tree of each scale; a tree marked *older* is read for its reasons, not copied.

### Which tree governs which scale

| Scale | Governing tree | Also documents it |
| --- | --- | --- |
| Monorepo: `apps/` and `packages/` | § 7 of this note | Monorepo com Bun § 2 (*older*: `apps/server`, `packages/config`, no `core` or `infra`); the template `docs/MONOREPO.md`, which each project fills |
| Capability package `packages/core/<c>` | § 7, "A capability package" | [Schema First](../schema-first/README.md) § 2 (where each schema lives) |
| Store `packages/infra/database` | § 9, "Infra" | the skill `drizzle-schema` |
| Server app `apps/api/src/` | § 8.1 | Monorepo com Bun § 3, "Fatia do servidor" (*older*) |
| Client app `apps/<client>/src/`, outside its features | § 8.2 | — |
| Client feature folder, generic React | § 8.2; exposure and imports in [React feature folder](../react/react-feature-folder.md) (`REACT-ARCH-*`) | decisões e divergências § 4 (*older*: `api/`, `types/`, `stores/`, `utils/`) |
| Client feature folder, TanStack Start admin | the skill `feature-scaffold`, `tanstack-start/layers.md` | — |
| Test cases | the skill `test-management`: `test-cases/<area>/<c>.md` | — |

### The whole tree, one capability

The trees of §§ 7 to 9 joined for one capability, `contracts`, served by one API and one admin. Every line is a unit or a role from those sections; nothing here adds a rule.

```
acme/
├── package.json · biome.json                     workspaces; boundary overrides (§ 13)
├── apps/
│   ├── api/src/
│   │   ├── index.ts · app.ts · env.ts            listen; composition root (type App); env read once
│   │   ├── http/                                 generic: problem format, CORS, auth context
│   │   └── features/contracts/                   entry adapters of the capability
│   │       ├── contracts.routes.ts · contracts.refusals.ts · contracts.routes.test.ts
│   │       └── index.ts                          door
│   └── admin/src/
│       ├── routes/ (or pages/)                   the router's files: mount a feature page, decide nothing
│       ├── layouts/                              frames and their providers; know no capability
│       ├── features/
│       │   ├── core/                             app-wide: the one API client, session, shell pieces
│       │   └── contracts/                        client side of the capability
│       │       ├── pages/ · components/ · hooks/ · lib/ (or api/)
│       │       └── index.ts                      door
│       ├── components/ · hooks/                  generic, used by two or more features
│       ├── config/                               constants.ts, vocabulary.ts, named configuration
│       └── env.ts
├── packages/
│   ├── core/
│   │   ├── shared/                               shared kernel: ids, money, Result
│   │   └── contracts/src/
│   │       ├── contracts.contract.ts · .use-cases.ts · .rules.ts · .refusals.ts · .gateways.ts
│   │       └── index.ts                          doors: ".", "./contract", "./gateways"
│   ├── infra/database/src/contracts/contracts.store.ts   implements the gateways
│   └── env/ · helpers/ · ui/ · vocabulary/       generic
└── test-cases/<area>/contracts.md                one scenario per acceptance criterion
```

The key `contracts` appears in five places; an audit that finds it under a second spelling (`contract`, `agreements`) in any of them has an `ARCH-01` finding.

### Where the trees disagree

| Point | This note | Other source | Governs |
| --- | --- | --- | --- |
| Server capability folder | `features/<c>/` (§ 8.1, `ARCH-APP-02`) | `ARCH-01`'s text also names `modules/<c>` | `features/<c>/`; `modules/<c>` is an earlier name a repository may still carry |
| Server slice files | `<c>.routes.ts`, `<c>.refusals.ts`; the contract in `core` | Monorepo com Bun: `<c>.schema.ts`, `<c>.mapper.ts` in the server slice | this note when the repository has `packages/core`; the older slice when the server is a BFF over a third-party upstream with no domain package |
| Client data folder | `lib/` (§ 8.2) | `api/` (the older React anatomy, Monorepo com Bun); `functions/` + `lib/` (TanStack Start profile) | the profile when the app matches its markers; otherwise the repository's own name, used the same way in every feature |
| Client schemas | the contract from `core`; a form's own schema | `types/` (the older React anatomy); `schemas/` (Monorepo com Bun); `forms/` (TanStack Start profile) | one name per repository; a folder with two kinds of content (schemas and derived types) is split (Monorepo com Bun § 3) |
| Router files inside a feature | the router's files stay in `routes/` or `pages/` at the app root | `features/<c>/routes/` with virtual routes (Monorepo com Bun); `route/` (TanStack Start profile) | the repository's router setup; a route moved into a feature needs the virtual route config or it disappears without an error |
| Client state | the layout's store, created per mount (`ARCH-APP-09`) | `stores/` inside the feature (the older React anatomy) | a feature's `stores/` only for state no layout owns and no server caches |

The repository's own `AGENTS.md` and `docs/ARCHITECTURE.md` win over every row: a repository that chose one name and uses it everywhere is consistent; a repository with two names for one role has a finding.

---

## References

- Bogard, [Vertical Slice Architecture](https://jimmybogard.com/vertical-slice-architecture/), 2018-04-19: organize by request; couple tightly inside a slice and loosely between slices.
- Martin, [Screaming Architecture](https://blog.cleancoder.com/uncle-bob/2011/09/30/Screaming-Architecture.html), 2011-09-30: the top of the tree names the use cases, not the framework.
- Hauer, [Package by Feature](https://phauer.com/2020/package-by-feature/), 2020-04-21: one package per feature; deleting a feature deletes its package.
- Grzybek, [Modular Monolith: A Primer](https://www.kamilgrzybek.com/blog/posts/modular-monolith-primer), 2019-12-02: one deployment unit, independent business modules with explicit contracts.
- Fowler, [Presentation Domain Data Layering](https://martinfowler.com/bliki/PresentationDomainDataLayering.html), 2015-08-26: domain-oriented top modules, layers inside them.
- [Feature-Sliced Design, Overview](https://feature-sliced.design/docs/get-started/overview), docs v2.1: layers, slices and segments for a front-end app.
- Garrido de Paz, [Hexagonal Architecture](https://jmgarridopaz.github.io/content/hexagonalarchitecture): the domain depends on nothing; ports belong to the application.
- Fowler, [Bounded Context](https://martinfowler.com/bliki/BoundedContext.html), 2014-01-15: a model is valid inside one boundary, with its own language.
- Turborepo, [Structuring a repository](https://turborepo.dev/docs/crafting-your-repository/structuring-a-repository): apps at the end of the graph; `exports` as the entry points.
- Nx, [Project dependency rules](https://nx.dev/docs/kb/project-dependency-rules): dependency rules by type and by scope, enforced by lint.
- [Bun, `bun lint`](https://bun.com/docs/lint): rules in `bunfig.toml`, reads ESLint configs and runs ESLint plugins.
- Biome, [`noRestrictedImports`](https://biomejs.dev/linter/rules/no-restricted-imports/) and [overrides](https://biomejs.dev/reference/configuration/#overrides): patterns per path, first match wins.
- [Sheriff](https://github.com/sheriff-arch/sheriff): modules, tags and dependency rules for TypeScript, as an ESLint plugin or the standalone CLI.
- [Feature Architecture Mental Model](feature-architecture-mental-model.md): the node and edge map this note's rules apply to.
- [Monorepo com Bun](../../referencias/monorepo-com-bun-estrutura-e-tooling.md): `MONO-*`.
- [React feature folder](../react/react-feature-folder.md): `REACT-ARCH-*`.
- [Arquitetura por capacidade: decisões e divergências](../../referencias/feature-based-architecture.md): the reasons behind this note and the source article.
- [Monorepo com Bun](../../referencias/monorepo-com-bun-estrutura-e-tooling.md)
- [Arquitetura por capacidade: decisões e divergências](../../referencias/feature-based-architecture.md)
- [Fronteira do BFF](../../referencias/fronteira-do-bff-forma-jornada-e-regra.md)
- [Sheriff](https://github.com/sheriff-arch/sheriff)
- [Bounded Context](https://martinfowler.com/bliki/BoundedContext.html)
- [Modular Monolith](https://www.kamilgrzybek.com/blog/posts/modular-monolith-primer)
- [Screaming Architecture](https://blog.cleancoder.com/uncle-bob/2011/09/30/Screaming-Architecture.html)
- [Package by Feature](https://phauer.com/2020/package-by-feature/)
- [Vertical Slice Architecture](https://jimmybogard.com/vertical-slice-architecture/)
- [Presentation Domain Data Layering](https://martinfowler.com/bliki/PresentationDomainDataLayering.html)
- [Feature-Sliced Design](https://feature-sliced.design/docs/get-started/overview)
- [ARCHITECTURE.md](../../../../templates/ARCHITECTURE.md)
- [MONOREPO.md](../../../../templates/docs/MONOREPO.md)
- [tanstack-start/layers.md](../../skills/feature-scaffold/references/tanstack-start/layers.md)
