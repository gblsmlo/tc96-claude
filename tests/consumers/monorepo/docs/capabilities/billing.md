# billing

Status: draft · Applies to: monorepo, feature-based

<!-- One line: what the business does here, with no screen or technology. -->

## Data it owns

<!-- Entities only this capability writes. -->

## Rules and refusals

<!-- Each business "no" this capability enforces. -->

## Vertical

<!-- One row per unit that carries the key billing. The layers: tc96 Feature Architecture § 3. -->

| Layer | Unit |
|---|---|
| Domain | `packages/core/billing` |
| Store | `packages/infra/<store>/src/billing` |
| Server app | `apps/<server>/src/features/billing` |
| Client app | `apps/<client>/src/features/billing` |

## Doors

<!-- What `packages/core/billing` exports. The doors a capability package has: tc96 Feature Architecture § 7, "A capability package". -->

| Export | Holds | Imported by |
|---|---|---|

## Reaches

<!-- Other capabilities this one needs. Also listed in index.md, "Edges between capabilities". -->

| Capability | Through | What |
|---|---|---|

## Features

<!-- A spec starts from specs/<c>/_template.md. Status: planned, active or shipped. -->

| Feature (who can do what, done when) | Spec | Status | PR |
|---|---|---|---|

## Tests

The level of each unit: [../TESTING.md](../TESTING.md), "By unit".
