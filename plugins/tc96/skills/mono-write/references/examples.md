---
description: The canonical code of the mono-write skill, one feature through one capability vertical (contract, refusals, rule, gateway, use-case, table, store, route, refusal map, wiring, client call, port, doors), each section naming the ARCH, DF-MONO and SCH rules it applies.
---

# Monorepo feature examples

The shape of the code the skill writes and the review compares against, checked
on zod 4.6.7, drizzle-orm 0.45.4, drizzle-kit 0.31.11, PGlite 0.6.3, elysia
1.4.32 and @elysiajs/eden 1.4.9 with `tsc --noEmit`, `bun test` and
`drizzle-kit generate`. The feature is the one of the worked example § 9: an
admin cancels an active contract, giving a reason; a closed contract cannot be
cancelled. Names (`contracts`, `@acme`) are placeholders; the structure is what
the skill copies. A project file that differs wins (step 1 of the skill); a
departure the project's docs require goes under `Open`.

Where this differs from the worked example § 9: the use-case takes the actor and
authorizes before it writes (`DF-MONO-03`), the command carries `expectedVersion`
and an idempotency key (`DF-MONO-04`, `DF-MONO-05`), the refusal union is
declared in the contract (`DF-MONO-02`), and `createApp` takes the database as a
parameter so a test passes PGlite. `Result` comes from `@acme/shell`:
`{ ok: true; value } | { ok: false; refusal }`.

## Contents

1. Contract
2. Refusals
3. Rules and their test
4. Gateways
5. Use-case and its test
6. Table and migration
7. Store and its tests
8. Route and refusal map
9. Wiring in `app.ts`
10. Client call
11. A port filled from another capability's door
12. The doors of the core package

## 1. Contract

Rules: `ARCH-10`, `SCH-02`, `SCH-05`, `SCH-06`, `DF-MONO-02`. Written first, by
hand, importing only Zod. The body is strict, the view lists what the caller may
see, and the command's refusals are a closed union.

`packages/core/contracts/src/contracts.contract.ts`:

```ts
import { z } from 'zod'

export const contractId = z.uuid()
export const contractStatus = z.enum(['active', 'cancelled', 'expired'])

export const actor = z.object({ userId: z.uuid(), role: z.enum(['admin', 'member']) })

export const cancelContractBody = z.strictObject({
  reason: z.string().trim().min(10).max(500),
  expectedVersion: z.number().int().nonnegative(),
})

export const contractView = z.object({
  id: contractId,
  status: contractStatus,
  cancelReason: z.string().nullable(),
  version: z.number().int().nonnegative(),
})

export const cancelContractRefusal = z.discriminatedUnion('kind', [
  z.object({ kind: z.literal('forbidden'), reason: z.literal('not-admin') }),
  z.object({ kind: z.literal('contract-not-found'), contractId }),
  z.object({ kind: z.literal('contract-not-active'), contractId, status: contractStatus }),
  z.object({ kind: z.literal('version-conflict'), contractId }),
])

export type ContractId = z.infer<typeof contractId>
export type ContractStatus = z.infer<typeof contractStatus>
export type Actor = z.infer<typeof actor>
export type CancelContractBody = z.infer<typeof cancelContractBody>
export type ContractView = z.infer<typeof contractView>
export type CancelContractRefusal = z.infer<typeof cancelContractRefusal>
```

## 2. Refusals

Rules: `ARCH-APP-05`. A business "no" is a typed value built here; no HTTP
status, no thrown error.

`packages/core/contracts/src/contracts.refusals.ts`:

```ts
import type { CancelContractRefusal as Refusal, ContractId, ContractStatus } from './contracts.contract'

export const forbidden = (): Refusal => ({ kind: 'forbidden', reason: 'not-admin' })
export const contractNotFound = (contractId: ContractId): Refusal => ({ kind: 'contract-not-found', contractId })
export const versionConflict = (contractId: ContractId): Refusal => ({ kind: 'version-conflict', contractId })
export const contractNotActive = (contractId: ContractId, status: ContractStatus): Refusal => ({
  kind: 'contract-not-active',
  contractId,
  status,
})
```

## 3. Rules and their test

Rules: `ARCH-APP-01`, `SCH-11`, `DF-MONO-03`. Pure: no I/O, no clock, no
framework. The authorization is the first check, with an accepted and a refused
case in the test.

`packages/core/contracts/src/contracts.rules.ts`:

```ts
import type { Actor, CancelContractRefusal, ContractView } from './contracts.contract'
import { contractNotActive, forbidden } from './contracts.refusals'

export function canCancel(actor: Actor, contract: ContractView): CancelContractRefusal | null {
  if (actor.role !== 'admin') return forbidden()
  if (contract.status !== 'active') return contractNotActive(contract.id, contract.status)
  return null
}
```

`packages/core/contracts/src/contracts.rules.test.ts`:

```ts
import { expect, test } from 'bun:test'
import type { Actor, ContractView } from './contracts.contract'
import { canCancel } from './contracts.rules'

const admin: Actor = { userId: crypto.randomUUID(), role: 'admin' }
const active: ContractView = { id: crypto.randomUUID(), status: 'active', cancelReason: null, version: 0 }

test('an admin may cancel an active contract', () => {
  expect(canCancel(admin, active)).toBeNull()
})

test('a member is refused', () => {
  expect(canCancel({ ...admin, role: 'member' }, active)).toMatchObject({ kind: 'forbidden' })
})

test('a contract that is not active is refused', () => {
  expect(canCancel(admin, { ...active, status: 'expired' })).toMatchObject({ kind: 'contract-not-active' })
})
```

## 4. Gateways

Rules: `ARCH-04`, `ARCH-05`. The port belongs to the domain and speaks in
contract types; the database library appears nowhere in `core`.

`packages/core/contracts/src/contracts.gateways.ts`:

```ts
import type { ContractId, ContractView } from './contracts.contract'

export type CancelInput = {
  id: ContractId
  actorId: string
  idempotencyKey: string
  reason: string
  expectedVersion: number
  at: Date
}

export interface ContractsGateway {
  findById(id: ContractId): Promise<ContractView | null>
  findCancellation(actorId: string, idempotencyKey: string): Promise<ContractView | null>
  cancel(input: CancelInput): Promise<ContractView | null>
}
```

## 5. Use-case and its test

Rules: `DF-MONO-03`, `ARCH-APP-04`, `DF-MONO-04`. The use-case receives its
gateways and clock, replays a stored answer for a repeated key, authorizes
before it writes, and turns a null from the version-checked write into a
refusal. The test passes an in-memory gateway.

`packages/core/contracts/src/contracts.use-cases.ts`:

```ts
import type { Result } from '@acme/shell'
import type {
  Actor,
  CancelContractBody,
  CancelContractRefusal,
  ContractId,
  ContractView,
} from './contracts.contract'
import type { ContractsGateway } from './contracts.gateways'
import { contractNotFound, versionConflict } from './contracts.refusals'
import { canCancel } from './contracts.rules'

type Deps = { contracts: ContractsGateway; clock: () => Date }
type CancelCommand = { id: ContractId; body: CancelContractBody; idempotencyKey: string }

export function createContractsUseCases({ contracts, clock }: Deps) {
  return {
    getContract(id: ContractId): Promise<ContractView | null> {
      return contracts.findById(id)
    },

    async cancelContract(
      actor: Actor,
      command: CancelCommand,
    ): Promise<Result<ContractView, CancelContractRefusal>> {
      const replay = await contracts.findCancellation(actor.userId, command.idempotencyKey)
      if (replay) return { ok: true, value: replay }

      const contract = await contracts.findById(command.id)
      if (!contract) return { ok: false, refusal: contractNotFound(command.id) }

      const refusal = canCancel(actor, contract)
      if (refusal) return { ok: false, refusal }

      const saved = await contracts.cancel({
        id: command.id,
        actorId: actor.userId,
        idempotencyKey: command.idempotencyKey,
        reason: command.body.reason,
        expectedVersion: command.body.expectedVersion,
        at: clock(),
      })
      if (!saved) return { ok: false, refusal: versionConflict(command.id) }
      return { ok: true, value: saved }
    },
  }
}

export type ContractsUseCases = ReturnType<typeof createContractsUseCases>
```

`packages/core/contracts/src/contracts.use-cases.test.ts`:

```ts
import { expect, test } from 'bun:test'
import type { Actor, ContractView } from './contracts.contract'
import type { ContractsGateway } from './contracts.gateways'
import { createContractsUseCases } from './contracts.use-cases'

const admin: Actor = { userId: crypto.randomUUID(), role: 'admin' }

function setup() {
  let current: ContractView = { id: crypto.randomUUID(), status: 'active', cancelReason: null, version: 0 }
  const seen = new Map<string, ContractView>()
  const gateway: ContractsGateway = {
    findById: async (id) => (id === current.id ? current : null),
    findCancellation: async (actorId, key) => seen.get(`${actorId}:${key}`) ?? null,
    cancel: async ({ actorId, idempotencyKey, reason, expectedVersion }) => {
      if (current.version !== expectedVersion || current.status !== 'active') return null
      current = { ...current, status: 'cancelled', cancelReason: reason, version: current.version + 1 }
      seen.set(`${actorId}:${idempotencyKey}`, current)
      return current
    },
  }
  const useCases = createContractsUseCases({ contracts: gateway, clock: () => new Date('2026-01-01') })
  const body = { reason: 'Customer asked to leave', expectedVersion: 0 }
  return { useCases, command: { id: current.id, body, idempotencyKey: crypto.randomUUID() } }
}

test('an admin cancels an active contract', async () => {
  const { useCases, command } = setup()
  expect(await useCases.cancelContract(admin, command)).toMatchObject({ ok: true, value: { version: 1 } })
})

test('a member is refused before anything is written', async () => {
  const { useCases, command } = setup()
  const member: Actor = { ...admin, role: 'member' }
  expect(await useCases.cancelContract(member, command)).toMatchObject({ ok: false, refusal: { kind: 'forbidden' } })
  expect(await useCases.getContract(command.id)).toMatchObject({ status: 'active' })
})

test('a stale version is a conflict', async () => {
  const { useCases, command } = setup()
  const stale = { ...command, body: { ...command.body, expectedVersion: 7 } }
  expect(await useCases.cancelContract(admin, stale)).toMatchObject({ refusal: { kind: 'version-conflict' } })
})

test('the same key twice has one effect', async () => {
  const { useCases, command } = setup()
  const first = await useCases.cancelContract(admin, command)
  expect(await useCases.cancelContract(admin, command)).toEqual(first)
})
```

## 6. Table and migration

Rules: `ARCH-04`, `SCH-09`. The tables live in `infra`, one file per capability
in `src/schemas/`; `drizzle-kit generate` writes the migration to `drizzle/`
(the Drizzle examples hold the shared columns and the config). The idempotency
table is infrastructure, not a capability's table.

`packages/infra/database/src/schemas/contracts.ts`:

```ts
import { integer, pgEnum, pgTable, text, timestamp, uuid } from 'drizzle-orm/pg-core'

export const contractStatus = pgEnum('contract_status', ['active', 'cancelled', 'expired'])

export const contracts = pgTable('contracts', {
  id: uuid().primaryKey().defaultRandom(),
  status: contractStatus().notNull().default('active'),
  version: integer().notNull().default(0),
  cancelReason: text(),
  cancelledAt: timestamp({ withTimezone: true }),
  createdAt: timestamp({ withTimezone: true }).notNull().defaultNow(),
})
```

`packages/infra/database/src/schemas/idempotency.ts`:

```ts
import { jsonb, pgTable, primaryKey, timestamp, uuid } from 'drizzle-orm/pg-core'

export const idempotencyKeys = pgTable(
  'idempotency_keys',
  {
    actorId: uuid().notNull(),
    key: uuid().notNull(),
    response: jsonb(),
    createdAt: timestamp({ withTimezone: true }).notNull().defaultNow(),
  },
  (t) => [primaryKey({ columns: [t.actorId, t.key] })],
)
```

The contract mirrors the table, so a drift test proves they agree
(`packages/infra/database/src/schemas/contracts.test.ts`):

```ts
import { expect, test } from 'bun:test'
import { getTableColumns } from 'drizzle-orm'
import { contractStatus as contractStatusSchema, contractView } from '@acme/core-contracts/contract'
import { contractStatus, contracts } from './contracts'

test('the contract view agrees with the table', () => {
  const columns = getTableColumns(contracts)
  for (const key of Object.keys(contractView.shape)) expect(columns).toHaveProperty(key)
  expect(contractStatusSchema.options).toEqual(contractStatus.enumValues)
})
```

## 7. Store and its tests

Rules: `ARCH-06`, `ARCH-07`, `DF-MONO-04`, `DF-MONO-05`. The update compares the
version and writes in one statement; zero rows is a `null`. The key is claimed,
the write runs and the answer is stored in one transaction, scoped to the actor.
The store reads its own tables only.

`packages/infra/database/src/client.ts`:

```ts
import { drizzle } from 'drizzle-orm/node-postgres'
import type { PgDatabase, PgQueryResultHKT } from 'drizzle-orm/pg-core'
import * as schema from './schemas'

export type Database = PgDatabase<PgQueryResultHKT, typeof schema>

export function createDatabase(url: string): Database {
  return drizzle(url, { schema, casing: 'snake_case' })
}
```

`packages/infra/database/src/contracts/contracts.store.ts`:

```ts
import { and, eq, sql } from 'drizzle-orm'
import { contractView, type ContractView } from '@acme/core-contracts/contract'
import type { ContractsGateway } from '@acme/core-contracts/gateways'
import type { Database } from '../client'
import { contracts } from '../schemas/contracts'
import { idempotencyKeys } from '../schemas/idempotency'

const toView = ({ id, status, cancelReason, version }: typeof contracts.$inferSelect): ContractView => ({
  id,
  status,
  cancelReason,
  version,
})

async function storedResponse(db: Database, actorId: string, key: string): Promise<ContractView | null> {
  const [row] = await db
    .select({ response: idempotencyKeys.response })
    .from(idempotencyKeys)
    .where(and(eq(idempotencyKeys.actorId, actorId), eq(idempotencyKeys.key, key)))
  return row?.response ? contractView.parse(row.response) : null
}

export function createContractsStore(db: Database): ContractsGateway {
  return {
    async findById(id) {
      const [row] = await db.select().from(contracts).where(eq(contracts.id, id))
      return row ? toView(row) : null
    },

    findCancellation: (actorId, key) => storedResponse(db, actorId, key),

    cancel({ id, actorId, idempotencyKey, reason, expectedVersion, at }) {
      return db.transaction(async (tx) => {
        const [claimed] = await tx
          .insert(idempotencyKeys)
          .values({ actorId, key: idempotencyKey })
          .onConflictDoNothing()
          .returning()
        if (!claimed) return storedResponse(tx, actorId, idempotencyKey)

        const [row] = await tx
          .update(contracts)
          .set({ status: 'cancelled', cancelReason: reason, cancelledAt: at, version: sql`${contracts.version} + 1` })
          .where(and(eq(contracts.id, id), eq(contracts.version, expectedVersion), eq(contracts.status, 'active')))
          .returning()
        const view = row ? toView(row) : null

        await tx
          .update(idempotencyKeys)
          .set({ response: view })
          .where(and(eq(idempotencyKeys.actorId, actorId), eq(idempotencyKeys.key, idempotencyKey)))
        return view
      })
    },
  }
}
```

The tests run on PGlite with the generated migration, through a helper in `src/testing.ts`
(`packages/infra/database/src/contracts/contracts.store.test.ts`):

```ts
import { expect, test } from 'bun:test'
import { contracts } from '../schemas/contracts'
import { createTestDatabase } from '../testing'
import { createContractsStore } from './contracts.store'

async function setup() {
  const db = await createTestDatabase()
  const [contract] = await db.insert(contracts).values({}).returning()
  const input = (idempotencyKey = crypto.randomUUID()) => ({
    id: contract!.id,
    actorId: crypto.randomUUID(),
    idempotencyKey,
    reason: 'Customer asked to leave',
    expectedVersion: 0,
    at: new Date('2026-01-01'),
  })
  return { store: createContractsStore(db), input }
}

test('two writers on the same version: one wins, one conflicts', async () => {
  const { store, input } = await setup()
  const results = await Promise.all([store.cancel(input()), store.cancel(input())])
  expect(results.filter(Boolean)).toHaveLength(1)
})

test('the same key twice has one effect', async () => {
  const { store, input } = await setup()
  const same = input()
  const saved = await store.cancel(same)
  expect(await store.cancel(same)).toEqual(saved)
  expect(saved).toMatchObject({ status: 'cancelled', version: 1 })
})
```

## 8. Route and refusal map

Rules: `ARCH-APP-03`, `DF-MONO-06`, `SCH-03`. The route validates params,
headers and body with the contract, calls one use-case and declares every status
it returns. The map gives each refusal one status and one `reason`; the problem
body carries nothing internal. `http/problem.ts` exports `problemSchema` (`type`,
`title`, `status`, optional `reason`) and its `Problem` type; `http/session.ts`
derives `actor` from the project's session.

`apps/api/src/features/contracts/contracts.routes.ts`:

```ts
import { Elysia } from 'elysia'
import { z } from 'zod'
import type { ContractsUseCases } from '@acme/core-contracts'
import { cancelContractBody, contractId, contractView } from '@acme/core-contracts/contract'
import { problemSchema } from '../../http/problem'
import { session } from '../../http/session'
import { toProblem } from './contracts.refusals'

export const contractsRoutes = (contracts: ContractsUseCases) =>
  new Elysia({ prefix: '/contracts' }).use(session).post(
    '/:id/cancel',
    async ({ params, body, headers, actor, status }) => {
      const result = await contracts.cancelContract(actor, {
        id: params.id,
        body,
        idempotencyKey: headers['idempotency-key'],
      })
      if (result.ok) return result.value
      const problem = toProblem(result.refusal)
      return status(problem.status, problem.body)
    },
    {
      params: z.object({ id: contractId }),
      headers: z.object({ 'idempotency-key': z.uuid() }),
      body: cancelContractBody,
      response: { 200: contractView, 403: problemSchema, 404: problemSchema, 409: problemSchema, 422: problemSchema },
    },
  )
```

`apps/api/src/features/contracts/contracts.refusals.ts`:

```ts
import type { CancelContractRefusal } from '@acme/core-contracts/contract'
import type { Problem } from '../../http/problem'

type Mapped = { status: 403 | 404 | 409 | 422; body: Problem }

const problem = (status: Mapped['status'], type: string, title: string, reason?: string): Mapped => ({
  status,
  body: { type, title, status, reason },
})

export function toProblem(refusal: CancelContractRefusal): Mapped {
  switch (refusal.kind) {
    case 'forbidden':
      return problem(403, 'forbidden', 'Only an admin can cancel a contract', refusal.reason)
    case 'contract-not-found':
      return problem(404, 'contract-not-found', 'Contract not found')
    case 'version-conflict':
      return problem(409, 'version-conflict', 'The contract changed', 'version-conflict')
    case 'contract-not-active':
      return problem(422, 'contract-not-active', 'Only an active contract can be cancelled', 'contract-not-active')
  }
}
```

The test of the map reads the status and the reason of each refusal
(`apps/api/src/features/contracts/contracts.refusals.test.ts`):

```ts
import { expect, test } from 'bun:test'
import type { CancelContractRefusal } from '@acme/core-contracts/contract'
import { toProblem } from './contracts.refusals'

const contractId = crypto.randomUUID()

const cases: [CancelContractRefusal, number, string | undefined][] = [
  [{ kind: 'forbidden', reason: 'not-admin' }, 403, 'not-admin'],
  [{ kind: 'contract-not-found', contractId }, 404, undefined],
  [{ kind: 'version-conflict', contractId }, 409, 'version-conflict'],
  [{ kind: 'contract-not-active', contractId, status: 'expired' }, 422, 'contract-not-active'],
]

for (const [refusal, status, reason] of cases) {
  test(`${refusal.kind} maps to ${status}`, () => {
    expect(toProblem(refusal)).toMatchObject({ status, body: { status, reason } })
  })
}
```

## 9. Wiring in `app.ts`

Rules: `ARCH-APP-04`, `ARCH-11`. The one file that sees domain and infra: it
builds the stores, the ports and the use-cases and passes them in. The
entrypoint (`main.ts`) reads `env.ts` and calls `createApp` with
`createDatabase(env.DATABASE_URL)`. `App` is the type the client imports.

`apps/api/src/app.ts`:

```ts
import { Elysia } from 'elysia'
import { createBillingUseCases } from '@acme/core-billing'
import { createContractsUseCases } from '@acme/core-contracts'
import { createContractsStore, type Database } from '@acme/infra-database'
import { billingRoutes } from './features/billing'
import { contractsRoutes } from './features/contracts'

export function createApp({ db, clock }: { db: Database; clock: () => Date }) {
  const contracts = createContractsUseCases({ contracts: createContractsStore(db), clock })
  const billing = createBillingUseCases({
    contracts: { isActive: async (id) => (await contracts.getContract(id))?.status === 'active' },
  })
  return new Elysia().use(contractsRoutes(contracts)).use(billingRoutes(billing))
}

export type App = ReturnType<typeof createApp>
```

## 10. Client call

Rules: `ARCH-APP-06`, `ARCH-12`, `SCH-03`, `DF-MONO-07`. One `treaty<App>`
imports the API type only. The call in `lib/` takes the body type from the
contract (a type import) and translates the answer; the key is created by the
caller at the submit.

`apps/admin/src/features/core/api-client.ts`:

```ts
import { treaty } from '@elysiajs/eden'
import type { App } from '@acme/api/app'
import { clientEnv } from '../../client-env'

export const api = treaty<App>(clientEnv.VITE_API_URL, { fetch: { credentials: 'include' } })
```

`apps/admin/src/features/contracts/lib/contracts-api.ts`:

```ts
import type { CancelContractBody } from '@acme/core-contracts/contract'
import { api } from '../../core/api-client'

export async function cancelContract(id: string, body: CancelContractBody, idempotencyKey: string) {
  const { data, error } = await api.contracts({ id }).cancel.post(body, {
    headers: { 'idempotency-key': idempotencyKey },
  })
  if (error) return { ok: false as const, problem: error.value }
  return { ok: true as const, view: data }
}
```

## 11. A port filled from another capability's door

Rules: `ARCH-05`, `ARCH-07`, `ARCH-08`. Billing needs to know whether a contract
is active. It declares the port it needs in its own gateways; `app.ts` (§ 9)
fills it from the contracts use-cases, the owner's door, not its tables.

`packages/core/billing/src/billing.gateways.ts`:

```ts
export interface ActiveContractsPort {
  isActive(contractId: string): Promise<boolean>
}
```

## 12. The doors of the core package

Rules: `ARCH-08`, `ARCH-10`. Three doors: the main entry re-exports the use-case
factory and its type; `./contract` is the isomorphic entry the browser may
import values from; `./gateways` is the port, read by `infra`. No other file is
imported from outside.

`packages/core/contracts/package.json`:

```json
{
  "name": "@acme/core-contracts",
  "private": true,
  "type": "module",
  "exports": { ".": "./src/index.ts", "./contract": "./src/contracts.contract.ts", "./gateways": "./src/contracts.gateways.ts" },
  "dependencies": { "@acme/shell": "workspace:*", "zod": "4.6.7" }
}
```

`packages/core/contracts/src/index.ts`:

```ts
export { createContractsUseCases } from './contracts.use-cases'
export type { ContractsUseCases } from './contracts.use-cases'
```
