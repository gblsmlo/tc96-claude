---
description: Which contract file a project uses by its shape. The kinds of schema, what the contract's entry may import and the one-source rule are Schema First's.
---

# Placement

The kind of each schema and where it lives:
[../../../docs/schema-first/README.md](../../../docs/schema-first/README.md)
§ 2 (`SCH-01`). What the contract's entry may import: § 7 (`SCH-05`).
Why the contract is written by hand even when it mirrors a table: § 4.

## 1 Where the contract lives

The first yes wins.

| # | The project | Contract file | Entry |
| --- | --- | --- | --- |
| 1 | already has `*.contract.ts` files (project.md § 1) | next to its capability's sibling files, named as they are | the one its neighbours use |
| 2 | `mono` or `bff` | `packages/core/<c>/src/<c>.contract.ts` | `"./contract": "./src/<c>.contract.ts"` in the `exports` of `packages/core/<c>/package.json` |
| 3 | `single`, server code present (project.md § 1) | the path the person gave (project.md § 2) | none: imported by path |
| 4 | `single`, no server code: a client of an API we do not own | no contract: kind 6 of Schema First § 2, written with `zod` | — |

The shared kernel's contract is
`packages/core/shared/src/shared.contract.ts`, entry `"./contract"`. The
`.` entry of `packages/core/<c>` stays for use-cases, refusals and types;
a client imports values only from `./contract`. These paths are the
Contract and Shared kernel nodes of
[../../../docs/architecture/mental-model.md](../../../docs/architecture/mental-model.md)
§ 2.
