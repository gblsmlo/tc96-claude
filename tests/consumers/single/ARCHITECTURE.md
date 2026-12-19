# Architecture

Status: draft · Applies to: ...

<!-- This project's map: where it applies the disciplines linked under "Decisions in force". The disciplines are defined there, never here. Not a file listing. -->

Which doc governs which decision: [docs/index.md](docs/index.md). In a
monorepo, apps, packages and folders: [docs/MONOREPO.md](docs/MONOREPO.md);
capabilities: [docs/capabilities/index.md](docs/capabilities/index.md).

## Domains

<!-- Single app: one row per domain. Monorepo: leave this out; the capability catalog replaces it. -->

| Domain | Owns | Lives in |
|---|---|---|
| ... | ... | ... |

## Layers

<!-- Who may import whom in this project. Layers, direction and boundaries: Feature Architecture §§ 4–5. -->

## Enforcement

<!-- One row per rule a machine checks. The checks available: Feature Architecture § 13. -->

| Rule | Checked by | Command |
|---|---|---|
| ... | ... | ... |

## Decisions in force

<!-- Each tc96 discipline the project follows, with its version. Keep the rows that apply. -->

| Decision | Doc | Version |
|---|---|---|
| Capabilities, layers, boundaries, scales | [tc96 Feature Architecture](https://github.com/gblsmlo/tc96-claude/blob/main/plugins/tc96/docs/architecture/feature-architecture.md) | — |
| Data flow: layers, contract, reconcile | [tc96 Data Flow](https://github.com/gblsmlo/tc96-claude/blob/main/plugins/tc96/docs/data-flow/README.md) | 1.1.0 |
| Schemas: one source, everything derived | [tc96 Schema First](https://github.com/gblsmlo/tc96-claude/blob/main/plugins/tc96/docs/schema-first/README.md) | 1.0.0 |
| Monorepo: contract package, API route, refusal map | [tc96 Data Flow, monorepo](https://github.com/gblsmlo/tc96-claude/blob/main/plugins/tc96/docs/data-flow/monorepo.md) | 1.1.0 |
| BFF: server functions, queries, mutations | [tc96 Data Flow, BFF](https://github.com/gblsmlo/tc96-claude/blob/main/plugins/tc96/docs/data-flow/bff.md) | 1.1.0 |
| Test levels | [docs/TESTING.md](docs/TESTING.md) | — |
