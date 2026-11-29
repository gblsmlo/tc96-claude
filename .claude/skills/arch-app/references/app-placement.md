# App placement — where a piece goes inside one app

The anatomy and the rules are in [Feature Architecture](../../../docs/architecture/feature-architecture.md) § 8 and § 11. This file is the lookup an agent walks.

## First: which app?

| The app's `package.json` depends on… | Kind | Capability folder | Generic layer |
| --- | --- | --- | --- |
| an HTTP framework (`elysia`, `hono`, `express`, `fastify`) | server | `src/features/<c>/` | `src/http/` |
| a UI framework or Vite (`react`, `vite`, `astro`, `@tanstack/react-router`) | client | `src/features/<c>/` | `src/layouts/`, `components/`, `hooks/`, `config/` |

Every app names its capability folder `features/<c>/`, server or client: one vocabulary across the apps. The `<c>` is the key of the capability package in `packages/core/<c>`. A folder with another key is a finding (`ARCH-01`), unless it is app-only (`features/health`, `features/core`).

## Server app

| Piece | Goes to | Never |
| --- | --- | --- |
| an HTTP route of capability `<c>` | `src/features/<c>/<c>.routes.ts` | `src/routes/`, a file per endpoint at the top |
| a job or a webhook of `<c>` | `src/features/<c>/<c>.jobs.ts`, `<c>.webhooks.ts` | a top-level `jobs/` grouping every capability |
| refusal → problem | `src/features/<c>/<c>.refusals.ts` | the domain (`ARCH-APP-05`) |
| building a store, a provider client or a use-case | `src/app.ts`, the composition root | a feature folder (`ARCH-APP-03`, `ARCH-APP-04`) |
| the problem format, CORS, auth context, tracing | `src/http/` | a feature folder; `http/` never imports a feature (`ARCH-09`) |
| reading the environment | `src/env.ts` | a feature folder, a package (`ARCH-11`) |
| a business decision ("a closed contract cannot be cancelled") | `packages/core/<c>/src/<c>.rules.ts` | anywhere in the app (`ARCH-APP-01`) |
| `type App` for the clients | `src/app.ts`, exposed as `exports: { "./app": "./src/app.ts" }` | another file; a runtime export |

A feature's `index.ts` exports its module factory (and the job or webhook factories), and whatever another feature of the app may read, such as its model; a feature is reached from outside only through it. `app.ts` mounts each module with its use-cases:

```ts
export const app = new Elysia()
  .use(http)
  .use(contractsRoutes(contracts))
  .use(billingRoutes(billing))
export type App = typeof app
```

## Client app

| Piece | Goes to | Never |
| --- | --- | --- |
| the API client | `src/features/core/api/api-client.ts`, one `treaty<App>` | a second instance, a raw `fetch` to the API (`ARCH-APP-06`) |
| a query or a mutation of `<c>` | `src/features/<c>/api/` | a component, a route |
| a screen piece of `<c>` | `src/features/<c>/components/` | `src/components/` (generic only) |
| a form schema of `<c>` that speaks to the person (its own messages, fields the payload lacks) | `src/features/<c>/forms/` | the domain's main entry (`ARCH-12`) |
| a check of a payload before sending it, or a form that maps one to one onto it | the contract's isomorphic entry, as a value: `import { createTaskBody } from '@<scope>/core-<c>/contract'` | a contract entry that reaches the ORM; the domain's use-cases or rules (`ARCH-12`) |
| a payload type | derived: `import type` from `@<scope>/core-<c>/contract`, or inferred from the Eden call | written by hand (`ARCH-APP-06`, `BFF-07`) |
| code of a full-stack client that runs on the server (a server function, a server route's handler, the server env) | `src/server/`, a `*.server.ts` file, or a file of the feature that declares the server function | a screen file: what a screen imports ships to the browser (`ARCH-12`) |
| a route file | the router's folder (`src/pages/` in Astro, `src/routes/` in TanStack Router): a document layout and the feature page it mounts (`REACT-ARCH-09`) | state, a request, a decision |
| the screen of one state of `<c>` | `src/features/<c>/pages/<plural>-page.tsx` (the list), `<singular>-single-page.tsx` (one item), `<plural>-empty-page.tsx` (nothing yet), `<singular>-error-page.tsx` (failed); each wraps a layout (`ARCH-APP-08`) | the frame drawn in the page |
| the frame of a set of screens (brand, title, notice region, navigation) and its providers | `src/layouts/<name>-layout.tsx`, with its store in `<name>-store.ts`; at a second app, `@<scope>/ui/layouts` (`ARCH-APP-09`) | a capability's data or word; a module-level store |
| the document shell (`<html>`, head) | `src/layouts/<name>-layout.astro`, or the root route | a provider |
| the frame that stays between screens (brand, sections, account) under a persistent private route | `src/layouts/<app>-shell.tsx`, mounted by that route; the sections in `src/config/navigation.ts` | the screen's title or notice (the screen layout's) |
| a layout two apps use | `@<scope>/ui/layouts/<name>-layout.tsx`, generic, with the header and words as props; each app wraps it in its own `src/layouts/<name>-layout.tsx` | an app's brand or words inside the shared one |
| a hook that knows no capability | `src/hooks/` | a feature's hook used by one feature (it stays there) |
| a fixed value: a page size, a route, a limit | `src/config/constants.ts` (`ARCH-APP-10`) | inline in a component |
| a word the product shows | `src/config/vocabulary.ts`, keyed by capability or layout (`ARCH-APP-10`) | inline in a component |
| other static configuration | `src/config/<what-it-configures>.ts` | I/O, the environment |
| a visual primitive with no domain | `packages/ui` or `src/components/ui/` | a feature folder |
| reading the environment | `src/env.ts` | a feature file, `config/` |
| a business decision | `packages/core/<c>` | the client (`ARCH-APP-01`, `BFF-01`) |

Inside `features/<c>/`, which subfolder, what goes in the barrel and who may import it is `react-structure`'s (`REACT-ARCH-*`). The barrel of a client feature exports the pages the router mounts.

## Writing a page and its layout

1. **The page picks the state.** The list page and the single page call the feature's hook and return, from its answer, the error page, the empty page, or their own screen. The empty and the error pages are pages too: each wraps the layout, so every state has the frame.
2. **The layout draws the frame and provides.** It creates its store when it mounts (`useState(createStore)`), hands it down by context, and exposes one selector hook (`useWorkspace(selector)`) that throws outside the layout. A component anywhere inside reads or posts through that hook, never through a module import of the store.
3. **The layout knows no capability.** What the frame shows comes from the page, as a prop (`title`) or a slot; the page passes it from the vocabulary.
4. **Words and values come from `config/`.** The page reads `vocabulary.<c>.*` and `ROUTES`; no copy and no path is written inline.
5. **Each state has a test.** The page is rendered with the API answered by a spy on `fetch`, once per state: the list, nothing yet, each failure, and what a component posts to the layout.

## Two clients (`web` and `admin`)

| What both need | Where |
| --- | --- |
| the shape of a payload | already shared: the contract types in `core` |
| a visual component with no domain | `packages/ui` |
| product text | `packages/vocabulary` |
| the same query keys or hook, written twice | keep both until the copies diverge or a third client appears; then a package, with `MONO-01`'s evidence |
| a component of one client | never imported by the other (`ARCH-APP-07`) |

## Stalled answers

| You hear | Answer |
| --- | --- |
| "the route is small, query the database there" | `ARCH-APP-03`: a use-case behind a gateway; the feature's module calls it |
| "the empty state is just an `if` in the list page" | `ARCH-APP-08`: it is a page of its own (`<plural>-empty-page`), wrapping the same layout, so it has the frame and its own test |
| "make the notice store global, it is simpler" | `ARCH-APP-09`: a module-level store leaks between islands and between tests; the layout creates one when it mounts |
| "the admin needs the Zod schema of the contract for its form" | `ARCH-12` allows it when the contract entry is isomorphic (it reaches only the schema library): the form may parse the payload with it, and the server parses again. A form that speaks to the person (its own messages, a field the payload does not have) writes its own schema (`BFF-05`) |
| "import the use-case in the client, it is pure" | `ARCH-12`: from a domain, a client imports types and the isomorphic contract entry only; a decision runs on the server, and the client learns its result from the API (`BFF-06`) |
| "this check is only for the admin screen" | if it protects data, it is a rule in `core`, and the server enforces it; the client may repeat it for the person, never as the only check (`BFF-06`) |
| "put the API client in `libs/`" | it knows the API's `type App`, so it is not generic: `features/core/api/` |
| "a `features/cancel-contract/` folder for this ticket" | `ARCH-02`: the files go in `features/contracts/`, named after what they do |
