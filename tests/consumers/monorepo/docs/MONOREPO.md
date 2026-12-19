# Monorepo

Status: draft · Applies to: monorepo, feature-based

<!-- This repository's apps, packages and folders. Workspace types, direction and boundaries: Feature Architecture §§ 5 and 7. The roles of the data flow per unit: Data Flow, monorepo § 1. Record here only what this repository has. -->

Capabilities and the edges between them:
[capabilities/index.md](capabilities/index.md).

## Apps

<!-- One row per workspace under apps/. Kind: server or client, as Feature Architecture § 8 defines them. -->

| App | Kind | Entry kinds (HTTP, jobs, webhooks, screens) | Serves whom | Capabilities it serves | AGENTS.md |
|---|---|---|---|---|---|

Inside a server app: [Feature Architecture § 8.1](foundations/architecture.md#81-server-app-appsapi-appsworker);
the route and its refusal map: [Data Flow, monorepo § 5](foundations/data-flow-monorepo.md#5-the-api-route-and-its-refusal-map).
Inside a client app: [FRONTEND.md](FRONTEND.md).

## Packages

<!-- One row per workspace under packages/. Type: capability, shared kernel, store, provider or generic, from Feature Architecture § 7, "Workspace types". -->

| Package | Path | Type | Doors (`exports`) | Capabilities | AGENTS.md |
|---|---|---|---|---|---|

## Folders

<!-- The governing tree of each scale is Feature Architecture § 17. Fill "Here" only where this repository departs from it, and say why. -->

| Scale | Governing tree | Here |
|---|---|---|
| `apps/` and `packages/` | [§ 7, "The tree"](foundations/architecture.md#the-tree) | ... |
| `packages/core/<c>` | [§ 7, "A capability package"](foundations/architecture.md#a-capability-package) | ... |
| server app `src/` | [§ 8.1](foundations/architecture.md#81-server-app-appsapi-appsworker) | ... |
| client app `src/` | [§ 8.2](foundations/architecture.md#82-client-app-appsweb-appsadmin) | ... |
| the rest | [§ 17](foundations/architecture.md#17-the-documented-folder-trees) | ... |

## Decisions in force

<!-- Links to the foundations: /ARCHITECTURE.md, "Decisions in force". Add a row only for a decision that is this repository's own. -->

| Decision | Doc |
|---|---|
