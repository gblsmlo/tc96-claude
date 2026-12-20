---
title: Feature Architecture, worked example and folder trees
kind: foundation
description: "One feature written through every layer of Feature Architecture (section 9) and the map of every documented folder tree, which one governs which scale and where they disagree (section 17). Read it to see the rules applied to code, or to audit a repository against the governing tree."
version: 1.0.0
origin: tc96-claude
local-changes: []
rules: [ARCH, ARCH-APP]
aliases:
  - Feature Architecture example
---
# Feature Architecture, worked example and folder trees

## Contents

- [9. A feature, end to end](#9-a-feature-end-to-end)
- [17. The documented folder trees](#17-the-documented-folder-trees)

Sections 9 and 17 of [Feature Architecture](feature-architecture.md), kept here under their own numbers because other docs cite them. The rules are in that note; this file adds none.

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
import type { Result } from '@acme/shell'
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

## 17. The documented folder trees

Every folder tree this repository documents, which one governs which scale, and where they disagree. An audit compares a repository with the governing tree of each scale; a tree marked *older* is read for its reasons, not copied.

### Which tree governs which scale

| Scale | Governing tree | Also documents it |
| --- | --- | --- |
| Monorepo: `apps/` and `packages/` | § 7 of this note | Monorepo com Bun § 2 (*older*: `apps/server`, `packages/config`, no `core` or `infra`); `docs/STRUCTURE.md`, which each project fills |
| Capability package `packages/core/<c>` | § 7, "A capability package" | [Schema First](schema-first.md) § 2 (where each schema lives) |
| Store `packages/infra/database` | § 9, "Infra" | the skill `drizzle-schema` |
| Server app `apps/api/src/` | § 8.1 | Monorepo com Bun § 3, "Fatia do servidor" (*older*) |
| Client app `apps/<client>/src/`, outside its features | § 8.2 | — |
| Client feature folder, generic React | § 8.2; exposure and imports in [React feature folder](../stack/react/react-feature-folder.md) (`REACT-ARCH-*`) | decisões e divergências § 4 (*older*: `api/`, `types/`, `stores/`, `utils/`) |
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
│   ├── shell/                                    values every capability shares: ids, money, Result
│   ├── core/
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
