---
name: feature-scaffold
description: 'Use when a new capability needs its screens in the client app of a repository born from tc96-mono (TanStack Start admin, one folder per route, `features/<c>/{server,api,route,components,forms,hooks,lib,config,vocabulary.ts}`) — "create the invoices feature in the admin", "scaffold the screens for projects", "boilerplate for a new feature", "what goes in each folder of a feature". Picks the shape (list and detail, detail and edit, action only, guard), creates only the layers it needs from templates (server functions, api calls, one page per state, route folders, vocabulary, navigation, the barrel), writes each layer''s tests and the test-cases file, and runs a probe for the structure''s known drifts. Not for whether it is a capability or where the domain lives (arch-monorepo), the api route (elysia-build), the inside of a component or hook (react-developer, react-hook), form validation (react-form), route mechanics beyond the scaffold (tanstack-router) or a journey test (playwright-build).'
source: "[Feature Architecture](../../docs/architecture/feature-architecture.md)"
tags:
  - skill
  - architecture
  - react
  - tanstack
  - scaffold
---

# feature-scaffold

> **Source:** [Feature Architecture](../../docs/architecture/feature-architecture.md) § 8.2 (the client app) and the target repository's own `AGENTS.md` and `docs/ARCHITECTURE.md` § 7, which win where they differ. What each folder may hold, and the shapes a feature takes, are in [layers.md](references/layers.md); the code is in [templates.md](references/templates.md).

Builds the client-app part of one capability so that it already follows the structure: the browser reaches the admin's server only through `server/`, the admin's server reaches `apps/api` only through `api/`, every screen state is a page in `route/`, every route is a folder, every word comes from the feature's own `vocabulary.ts`, and the barrel exports exactly what the outside imports. The frame a page renders in is the repository's, not this skill's.

## Scope

| The question is… | Go to |
| --- | --- |
| is this a capability? which package owns it? | `arch-monorepo` |
| where does a piece go in an app I am not scaffolding | `arch-app`, `react-structure` |
| the api route, its schema, `type App` | `elysia-build`, `elysia-schema`, `elysia-eden` |
| the domain, the store, the migration | `arch-monorepo`, `drizzle-*` |
| **the folders, files, routes and tests of the capability in the client app** | **this skill** |
| the component or hook once it exists | `react-developer`, `react-hook`, `react-form` |
| the test-case tree beyond this feature's file | `test-management` |
| the browser journey | `playwright-build` |

## Step 0 — Confirm the target

Run from the repository root:

```bash
bash "${CLAUDE_SKILL_DIR}/scripts/probe.sh" . --structure
```

It checks the markers of the structure (`apps/admin/src/routes/_authed/route.tsx`, `features/*/server/`, `config/vocabulary.ts`, `test-cases/`). If one is missing, the repository has not adopted it: stop and route to `arch-app`. Then read the repository's `AGENTS.md` (the client-app rules, the scoped test commands), how it declares routes (`src/routes.ts` with virtual file routes, or the file tree alone) and one existing feature end to end, for the page frame and the shell it uses; the repository wins over this skill.

## Step 1 — Gather the input

Ask once, as one list, only for what the code cannot tell:

1. The capability's folder name (plural, `invoices`), its singular (`invoice`) and its title in the product's language.
2. The api routes it calls, as `type App` already exposes them. **If a route does not exist, stop**: the api comes first (`elysia-build`), and the domain before it.
3. The permission resource (`invoice:<action>`), which decides the 403 states.
4. The shape (Step 2), unless the routes make it obvious.

## Step 2 — Pick the shape

| Shape | When | Layers it creates |
| --- | --- | --- |
| **List and detail** | the capability has a collection and one item (`tasks`) | `server/`, `api/`, `components/`, `route/` (list, single, empty, error, search), routes `<c>/index.tsx` and `<c>/$id.tsx`, `vocabulary.ts`, navigation |
| **Detail and edit** | one item reached from elsewhere, edited in place (`users/$id`) | `server/`, `api/`, `components/` (the form), `forms/` (its schema), `route/` (single, error), route `<c>/$id.tsx`, `vocabulary.ts` |
| **Action only** | a verb with no screen of its own (sign-out) | `server/`, `api/`, `hooks/`, one `components/` piece, `vocabulary.ts` |
| **Guard or session** | access decided before the screen (`auth`) | `server/`, `api/`, `lib/` (the pure decision), `route/` (the error boundary's page), `vocabulary.ts`, a pathless layout route |

Create only the layers of the shape. An empty folder is never scaffolded: `lib/` appears when a pure function or a shared query appears, `hooks/` when a screen action has state, `forms/` when a form's rules outgrow its component, `config/` when a fixed value that is not a word is read twice. The full table of what each folder can be is in [layers.md](references/layers.md).

## Step 3 — Write the files

Copy the shape's templates from [templates.md](references/templates.md), renaming `invoices` / `invoice` / `Invoice` / `Invoices`. Order, so the typecheck guides each step:

1. `api/` — one plain function per api call: Eden through `createApiClient()` from `features/core/api/api-client`, 403 → `forbiddenFrom(error.value)`, 404 → `null` (read) or `'not-found'` (write), anything else `throw`.
2. `server/` — one `createServerFn` per `api/` function: the validator from the domain's isomorphic contract (`@<scope>/<c>/contract`), the handler calls `api/`. Nothing else lives there.
3. `features/<c>/vocabulary.ts` (`<c>Vocabulary`, every word of the screens, internal: never in `index.ts`) and, for a list, the section's label in the app's `config/vocabulary.ts` (`navigation`) and its entry in `features/shell/navigation`. Words the shell and features share (`access`, `shell`) stay in the app's file.
4. `config/`, `lib/`, `forms/` when the shape needs them, then `components/`, then `route/` — one page per state, in the frame the repository's other features use; the list page picks the state from the loader's answer; `search.ts` holds the URL's schema and its defaults.
5. `index.ts` — `export *` only, of what a route file or a sibling feature imports. If the barrel would close an import cycle, the route files import from `route/<c>-route.ts` instead (see [layers.md](references/layers.md#the-barrel)).
6. Routes, one folder per route: `<c>/index.tsx` and `<c>/$id.tsx` under the private layout, each with `loader`, `errorComponent` and, for the list, `validateSearch`. A route file only mounts. If the app declares its routes in `src/routes.ts`, add each file there with the product's URL.
7. Run the app's build once: it regenerates `routeTree.gen.ts`, which is never edited by hand.

## Step 4 — Write the tests and the cases

| Layer | Test | Where |
| --- | --- | --- |
| `api/` | each answer: the value, 403 → `Forbidden`, 404, any other status throws | `apps/admin/test/<c>.test.ts`, inside `inRequest(visitorRequest(cookie))` with a spy on `fetch` |
| `route/` | each state renders its title and its way out | the app's page test file, `renderToStaticMarkup` inside a bare router |
| `lib/` | the pure decision, both sides of each limit | `apps/admin/test/<file>.test.ts` |
| routes | the app's route test, when it has one (a page outside the private layout, a dotted route name) | — |
| journey | the signed-in visitor sees the list, opens one, gets the 403 page | `apps/playwright/src/e2e/<c>/<c>.e2e.ts`, tagged |

Then write `test-cases/<area>/<c>.md` (or one file per scenario group under `test-cases/<c>/`, when the repository keeps a folder per capability) from the template: one scenario per acceptance criterion, each with its proof, the gaps listed with who decides (`test-management`). A click in a handler has no proof below e2e while the admin has no DOM preload: write it as a gap, never as a passing render test.

## Step 5 — Verify, then report

```bash
bash "${CLAUDE_SKILL_DIR}/scripts/probe.sh" . invoices    # the feature's drifts: exit 0 clean, 1 with hits
cd apps/admin && bun run typecheck && bun test ./test/invoices.test.ts   # plus the page and route test files the repository has
bun run --filter '<scope>/boundaries' test                 # from the root: imports and barrels
cd apps/playwright && bun --bun --env-file=.env.example playwright test --list src/e2e/invoices/
```

Pass `./` paths to `bun test`: a bare word matches by substring. Report the files created per layer, the shape chosen and why, each run with time, files, tests, passed, failed, skipped, the gaps of the cases file, and what did not run (the e2e needs the suite's `.env` and the three apps).

## Self-check

- [ ] The api routes existed before the scaffold; no client file invents a payload type.
- [ ] No `createServerFn` outside `server/`; no function of `api/` called from a component, hook or page.
- [ ] One page per state, in `route/`, in the frame the repository's other features use; a 403 is a page, never a redirect or the error boundary.
- [ ] Every route with a `loader` has an `errorComponent`; every route is a folder under the private layout, declared in `src/routes.ts` when the app has one.
- [ ] No word written in a component: the words in `features/<c>/vocabulary.ts`, fixed values in `features/<c>/config/`; the app's `config/vocabulary.ts` gained only the section's label, `features/shell` only its entry.
- [ ] The barrel is `export *` only, of what the outside imports; no file outside the feature imports a path inside it but `route/<c>-route.ts`.
- [ ] Each layer created has its test; each criterion has a scenario; each unproven one is a gap with an owner.
- [ ] The probe ran clean, or each hit is justified in the report.
