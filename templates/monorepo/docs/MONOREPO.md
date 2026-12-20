# Monorepo

Status: draft · Applies to: monorepo, feature-based

<!-- This repository's apps, packages and folders. Workspace types, direction and boundaries: Feature Architecture §§ 5 and 7. The roles of the data flow per unit: Data Flow, monorepo § 1. Record here only what this repository has. -->

Capabilities and the edges between them:
[capabilities/index.md](capabilities/index.md).

## Apps

<!-- One row per workspace under apps/. Kind: server or client, as Feature Architecture § 8 defines them. -->

| App | Kind | Entry kinds (HTTP, jobs, webhooks, screens) | Serves whom | Capabilities it serves | AGENTS.md |
|---|---|---|---|---|---|

Inside a server app: [Feature Architecture § 8.1](foundations/feature-architecture.md#81-server-app-appsapi-appsworker);
the route and its refusal map: [Data Flow, monorepo § 5](foundations/data-flow-monorepo.md#5-the-api-route-and-its-refusal-map).
Inside a client app: [FRONTEND.md](FRONTEND.md).

## Packages

<!-- One row per workspace under packages/, prefilled with the workspaces of Feature Architecture § 7, "Workspace types". Replace <scope> with the repository's scope and <c> with each capability key (one row per capability); delete a generic package this repository does not have. -->

| Package | Path | Type | Doors (`exports`) | Capabilities | AGENTS.md |
|---|---|---|---|---|---|
| `@<scope>/core-shared` | `packages/core/shared` | shared kernel | `.` | all | ... |
| `@<scope>/core-<c>` | `packages/core/<c>` | capability | `.`, `./contract`, `./gateways` | `<c>` | ... |
| `@<scope>/infra-database` | `packages/infra/database` | store | one factory per store, the database client | each capability with data | ... |
| `@<scope>/infra-<provider>` | `packages/infra/<provider>` | provider | the client factory | the capabilities that use it | ... |
| `@<scope>/env` | `packages/env` | generic | `.` | none | ... |
| `@<scope>/helpers` | `packages/helpers` | generic | `.` | none | ... |
| `@<scope>/vocabulary` | `packages/vocabulary` | generic | `.` | none | ... |
| `@<scope>/ui` | `packages/ui` | generic | `.` | none | ... |

## Folders

<!-- The governing tree of each scale is Feature Architecture § 17. "Here" is prefilled with the names that § 17, "Where the trees disagree", leaves to the repository, set to the governing tree's choice. Change a cell only where this repository departs, and say why. -->

| Scale | Governing tree | Here |
|---|---|---|
| `apps/` and `packages/` | [§ 7, "The tree"](foundations/feature-architecture.md#the-tree) | as the governing tree |
| `packages/core/<c>` | [§ 7, "A capability package"](foundations/feature-architecture.md#a-capability-package) | as the governing tree |
| server app `src/` | [§ 8.1](foundations/feature-architecture.md#81-server-app-appsapi-appsworker) | capability folder `features/<c>/`; slice files `<c>.routes.ts` and `<c>.refusals.ts`, with the contract in `packages/core/<c>` |
| client app `src/` | [§ 8.2](foundations/feature-architecture.md#82-client-app-appsweb-appsadmin) | data folder `features/<c>/lib/`; router files in `src/pages/` (`src/routes/` with TanStack Router); schemas: the contract from `core`, and a form's own schema; state: the layout's store |
| the rest | [§ 17](foundations/feature-architecture-example.md#17-the-documented-folder-trees) | ... |

## Decisions in force

<!-- Links to the foundations: /ARCHITECTURE.md, "Decisions in force". Add a row only for a decision that is this repository's own. -->

| Decision | Doc |
|---|---|
