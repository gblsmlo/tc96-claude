# Architecture

Status: draft · Applies to: ...

<!-- This project's map: where it applies the foundations listed under "Decisions in force". The foundations are defined in docs/foundations/, never here. Not a file listing. -->

Which doc governs which decision: [docs/index.md](docs/index.md). Where backend
code goes: [docs/BACKEND.md](docs/BACKEND.md); frontend:
[docs/FRONTEND.md](docs/FRONTEND.md).

## Domains

<!-- One row per domain. -->

| Domain | Owns | Lives in |
|---|---|---|
| ... | ... | ... |

## Layers

<!-- Who may import whom in this project. Layers, direction and boundaries: Feature Architecture §§ 4–5, at the app scale (§ 8). -->

## Enforcement

<!-- One row per rule a machine checks. The checks available: Feature Architecture § 13 and docs/stack/lint-enforcement.md. -->

| Rule | Checked by | Command |
|---|---|---|
| ... | ... | ... |

## Decisions in force

<!-- Each foundation the project follows. Keep the rows that apply; versions and local changes: docs/foundations/README.md. -->

| Decision | Doc |
|---|---|
| Capabilities, layers, boundaries, scales | [Feature Architecture](docs/foundations/architecture.md) |
| Data flow: layers, contract, reconcile | [Data Flow](docs/foundations/data-flow.md) |
| Schemas: one source, everything derived | [Schema First](docs/foundations/schema-first.md) |
| BFF: server functions, queries, mutations | [Data Flow, BFF](docs/foundations/data-flow-bff.md) |
| Test levels | [Testing](docs/foundations/testing.md); this project's: [docs/TESTING.md](docs/TESTING.md) |
| Accessibility target | [Accessibility](docs/foundations/accessibility.md) |
| Performance indicators | [Performance](docs/foundations/performance.md) |
| How docs are written and changed | [Documentation](docs/foundations/documentation.md) |
| Decisions taken since | [docs/decisions/](docs/decisions/README.md) |
