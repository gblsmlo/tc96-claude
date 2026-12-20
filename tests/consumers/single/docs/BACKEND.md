# Backend

Status: draft · Applies to: ...

<!-- This app's server side: where each layer of the data flow lives and what enters and leaves it. The layers, the roles and the rules are defined in the foundations linked below, never here. -->

## Entry points

<!-- One row per kind of entry: HTTP routes, jobs, webhooks, commands. -->

| Entry | Kind | Lives in | Serves whom | Domains |
|---|---|---|---|---|

## Layers

<!-- Where each role lives in this app. Roles: foundations/data-flow.md § 2; folder tree of a server app: foundations/feature-architecture.md § 8.1. -->

| Role | Lives in |
|---|---|
| Server boundary (route, handler) | ... |
| Service (use-cases, rules, refusals) | ... |
| Store | ... |
| Providers (external services) | ... |
| Composition root | ... |

## Outbound

<!-- Every external service this app calls. How each one fails: RELIABILITY.md, "Failure modes". -->

| Service | Used for | Reached through | Secret |
|---|---|---|---|

## See also

- Data stores, migrations, retention: [DATA.md](DATA.md)
- Security of the server: [SECURITY.md](SECURITY.md)
- Who retries, timeouts, limits: [RELIABILITY.md](RELIABILITY.md)
- Test level of each unit: [TESTING.md](TESTING.md)

## Decisions in force

| Decision | Doc |
|---|---|
| Layers, contract, refusals, idempotency, version | [Data Flow](foundations/data-flow.md) |
| Where each schema lives and what derives from it | [Schema First](foundations/schema-first.md) |
| Server app tree | [Feature Architecture § 8.1](foundations/feature-architecture.md#81-server-app-appsapi-appsworker) |
