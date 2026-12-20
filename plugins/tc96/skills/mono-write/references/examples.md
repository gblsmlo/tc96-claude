---
description: The canonical code of the mono-write skill, one feature through one capability vertical (contract, refusals, rule, gateway, use-case, table, store, session, route, refusal map, wiring, client call, port, doors), each section naming the ARCH, DF-MONO and SCH rules it applies.
---

# Monorepo feature examples

The shape of the code the skill writes and the review compares against, checked
on zod 4.6.7, drizzle-orm 0.45.4, drizzle-kit 0.31.11, PGlite 0.6.3, elysia
1.4.32 and @elysia/eden 1.4.10 with `tsc --noEmit`, `bun test` and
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
8. Session
9. Route, refusal map and route test
10. Wiring in `app.ts`
11. Client call and its test
12. A port filled from another capability's door
13. The doors of the core package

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
  z.object({ kind: z.literal('idempotency-key-reused'), contractId }),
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
export const idempotencyKeyReused = (contractId: ContractId): Refusal => ({ kind: 'idempotency-key-reused', contractId })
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

export type CancelAnswer =
  | { ok: true; view: ContractView }
  | { ok: false; failure: 'version-conflict' | 'idempotency-key-reused' }

export interface ContractsGateway {
  findById(id: ContractId): Promise<ContractView | null>
  findCancellation(input: CancelInput): Promise<CancelAnswer | null>
  cancel(input: CancelInput): Promise<CancelAnswer>
}
```

## 5. Use-case and its test

Rules: `DF-MONO-03`, `ARCH-APP-04`, `DF-MONO-04`. The use-case receives its
gateways and clock, replays a stored answer for a repeated key, authorizes
before it writes, and maps the gateway's failure (`version-conflict`,
`idempotency-key-reused`) to the contract's refusal union. The test passes an
in-memory gateway.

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
import type { CancelAnswer, CancelInput, ContractsGateway } from './contracts.gateways'
import { contractNotFound, idempotencyKeyReused, versionConflict } from './contracts.refusals'
import { canCancel } from './contracts.rules'

type Deps = { contracts: ContractsGateway; clock: () => Date }
type CancelCommand = { id: ContractId; body: CancelContractBody; idempotencyKey: string }
type Outcome = Result<ContractView, CancelContractRefusal>

function toOutcome(answer: CancelAnswer, id: ContractId): Outcome {
  if (answer.ok) return { ok: true, value: answer.view }
  const refusal = answer.failure === 'version-conflict' ? versionConflict(id) : idempotencyKeyReused(id)
  return { ok: false, refusal }
}

export function createContractsUseCases({ contracts, clock }: Deps) {
  return {
    async getContract(id: ContractId): Promise<Outcome> {
      const contract = await contracts.findById(id)
      return contract ? { ok: true, value: contract } : { ok: false, refusal: contractNotFound(id) }
    },

    async cancelContract(actor: Actor, command: CancelCommand): Promise<Outcome> {
      const input: CancelInput = {
        id: command.id,
        actorId: actor.userId,
        idempotencyKey: command.idempotencyKey,
        reason: command.body.reason,
        expectedVersion: command.body.expectedVersion,
        at: clock(),
      }
      const replay = await contracts.findCancellation(input)
      if (replay) return toOutcome(replay, command.id)

      const contract = await contracts.findById(command.id)
      if (!contract) return { ok: false, refusal: contractNotFound(command.id) }

      const refusal = canCancel(actor, contract)
      if (refusal) return { ok: false, refusal }

      return toOutcome(await contracts.cancel(input), command.id)
    },
  }
}

export type ContractsUseCases = ReturnType<typeof createContractsUseCases>
```

`packages/core/contracts/src/contracts.use-cases.test.ts`:

```ts
import { expect, test } from 'bun:test'
import type { Actor, ContractView } from './contracts.contract'
import type { CancelAnswer, ContractsGateway } from './contracts.gateways'
import { createContractsUseCases } from './contracts.use-cases'

const admin: Actor = { userId: crypto.randomUUID(), role: 'admin' }

function setup() {
  let current: ContractView = { id: crypto.randomUUID(), status: 'active', cancelReason: null, version: 0 }
  const seen = new Map<string, { reason: string; answer: CancelAnswer }>()
  const gateway: ContractsGateway = {
    findById: async (id) => (id === current.id ? current : null),
    findCancellation: async ({ idempotencyKey, reason }) => {
      const stored = seen.get(idempotencyKey)
      if (!stored) return null
      return stored.reason === reason ? stored.answer : { ok: false, failure: 'idempotency-key-reused' }
    },
    cancel: async ({ idempotencyKey, reason, expectedVersion }) => {
      if (current.version !== expectedVersion) return { ok: false, failure: 'version-conflict' }
      current = { ...current, status: 'cancelled', cancelReason: reason, version: current.version + 1 }
      const answer: CancelAnswer = { ok: true, view: current }
      seen.set(idempotencyKey, { reason, answer })
      return answer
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
  expect(await useCases.getContract(command.id)).toMatchObject({ ok: true, value: { status: 'active' } })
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

test('the same key with another reason is refused', async () => {
  const { useCases, command } = setup()
  await useCases.cancelContract(admin, command)
  const other = { ...command, body: { ...command.body, reason: 'A different reason entirely' } }
  expect(await useCases.cancelContract(admin, other)).toMatchObject({ refusal: { kind: 'idempotency-key-reused' } })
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
import { jsonb, pgTable, primaryKey, text, timestamp, uuid } from 'drizzle-orm/pg-core'

export const idempotencyKeys = pgTable(
  'idempotency_keys',
  {
    actorId: uuid().notNull(),
    key: uuid().notNull(),
    payloadHash: text().notNull(),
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
version and writes in one statement; zero rows is the failure `version-conflict`.
The key, the write and its stored answer share one transaction inside the store,
scoped to the actor, and the gateway takes no `tx`, so nothing transactional
reaches `core`. The key row carries a sha256 of the command (id, reason,
expected version): the same key with another hash is `idempotency-key-reused`,
with the same hash the stored answer. A concurrent duplicate waits on the key's
row and then reads the stored answer, so `request-in-progress` does not arise
with this design. The store reads its own tables only.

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
import { createHash } from 'node:crypto'
import { and, eq, sql } from 'drizzle-orm'
import { contractView, type ContractView } from '@acme/core-contracts/contract'
import type { CancelAnswer, CancelInput, ContractsGateway } from '@acme/core-contracts/gateways'
import type { Database } from '../client'
import { contracts } from '../schemas/contracts'
import { idempotencyKeys } from '../schemas/idempotency'

const toView = ({ id, status, cancelReason, version }: typeof contracts.$inferSelect): ContractView => ({
  id,
  status,
  cancelReason,
  version,
})

const hashOf = ({ id, reason, expectedVersion }: CancelInput) =>
  createHash('sha256').update(JSON.stringify([id, reason, expectedVersion])).digest('hex')

const keyIs = ({ actorId, idempotencyKey }: CancelInput) =>
  and(eq(idempotencyKeys.actorId, actorId), eq(idempotencyKeys.key, idempotencyKey))

async function storedAnswer(db: Database, input: CancelInput): Promise<CancelAnswer | null> {
  const [row] = await db.select().from(idempotencyKeys).where(keyIs(input))
  if (!row) return null
  if (row.payloadHash !== hashOf(input)) return { ok: false, failure: 'idempotency-key-reused' }
  return { ok: true, view: contractView.parse(row.response) }
}

export function createContractsStore(db: Database): ContractsGateway {
  return {
    async findById(id) {
      const [row] = await db.select().from(contracts).where(eq(contracts.id, id))
      return row ? toView(row) : null
    },

    findCancellation: (input) => storedAnswer(db, input),

    cancel(input) {
      return db.transaction(async (tx) => {
        const [claimed] = await tx
          .insert(idempotencyKeys)
          .values({ actorId: input.actorId, key: input.idempotencyKey, payloadHash: hashOf(input) })
          .onConflictDoNothing()
          .returning()
        if (!claimed) return (await storedAnswer(tx, input))!

        const [row] = await tx
          .update(contracts)
          .set({
            status: 'cancelled',
            cancelReason: input.reason,
            cancelledAt: input.at,
            version: sql`${contracts.version} + 1`,
          })
          .where(
            and(eq(contracts.id, input.id), eq(contracts.version, input.expectedVersion), eq(contracts.status, 'active')),
          )
          .returning()
        if (!row) {
          await tx.delete(idempotencyKeys).where(keyIs(input))
          return { ok: false, failure: 'version-conflict' }
        }

        const view = toView(row)
        await tx.update(idempotencyKeys).set({ response: view }).where(keyIs(input))
        return { ok: true, view }
      })
    },
  }
}
```

The tests run on PGlite with the generated migration, through a helper in
`src/testing.ts` that also re-exports the tables for seeding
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
  const answers = await Promise.all([store.cancel(input()), store.cancel(input())])
  expect(answers.filter((answer) => answer.ok)).toHaveLength(1)
  expect(answers).toContainEqual({ ok: false, failure: 'version-conflict' })
})

test('the same key and payload twice has one effect', async () => {
  const { store, input } = await setup()
  const same = input()
  const first = await store.cancel(same)
  expect(await store.cancel(same)).toEqual(first)
  expect(first).toMatchObject({ ok: true, view: { status: 'cancelled', version: 1 } })
})

test('the same key with another payload is refused', async () => {
  const { store, input } = await setup()
  const same = input()
  await store.cancel(same)
  expect(await store.cancel({ ...same, reason: 'Another reason entirely' })).toEqual({
    ok: false,
    failure: 'idempotency-key-reused',
  })
})
```

## 8. Session

Rules: `ELYSIA-LIFE-01`, `ELYSIA-LIFE-02`, `ELYSIA-LIFE-03`, `ELYSIA-CORE-03`. A
named plugin resolves the actor (never `derive`), scoped to the app that uses it,
and returns `status(401, problem)` when there is no valid session. The two
`x-user-*` headers are a placeholder for the project's session (a signed cookie,
a token); they are read from `request`, because the route's header schema strips
every header it does not declare. `http/problem.ts` exports `problemSchema`
(`type`, `title`, `status`, optional `reason`) and its `Problem` type.

`apps/api/src/http/session.ts`:

```ts
import { Elysia } from 'elysia'
import { actor } from '@acme/core-contracts/contract'
import type { Problem } from './problem'

const unauthenticated: Problem = { type: 'unauthenticated', title: 'Sign in to continue', status: 401 }

export const session = new Elysia({ name: 'session' }).resolve({ as: 'scoped' }, ({ request, status }) => {
  const parsed = actor.safeParse({
    userId: request.headers.get('x-user-id'),
    role: request.headers.get('x-user-role'),
  })
  if (!parsed.success) return status(401, unauthenticated)
  return { actor: parsed.data }
})
```

## 9. Route, refusal map and route test

Rules: `ARCH-APP-03`, `DF-MONO-06`, `SCH-03`, `ELYSIA-TYPE-06`, `ELYSIA-CORE-09`.
The route validates params, headers and body with the contract (the id is a
uuid, no coercion), calls one use-case and declares every status it returns,
`401` included. The map gives each refusal one status and one `reason`; the
problem body carries nothing internal.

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
      response: {
        200: contractView,
        401: problemSchema,
        403: problemSchema,
        404: problemSchema,
        409: problemSchema,
        422: problemSchema,
      },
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
    case 'idempotency-key-reused':
      return problem(422, 'idempotency-key-reused', 'The key was used for another request', 'idempotency-key-reused')
    case 'contract-not-active':
      return problem(422, 'contract-not-active', 'Only an active contract can be cancelled', 'contract-not-active')
  }
}
```

The route test goes through `app.handle` on a `createApp` built with a PGlite
database and a fixed clock: the accepted case, a body that fails the contract,
no session, and each refusal of the map
(`apps/api/src/features/contracts/contracts.routes.test.ts`):

```ts
import { expect, test } from 'bun:test'
import { contracts, createTestDatabase } from '@acme/infra-database/testing'
import { createApp } from '../../app'

const userId = crypto.randomUUID()
const body = { reason: 'Customer asked to leave', expectedVersion: 0 }

async function setup() {
  const db = await createTestDatabase()
  const [contract] = await db.insert(contracts).values({}).returning()
  const app = createApp({ db, clock: () => new Date('2026-01-01') })
  const cancel = (id: string, headers: Record<string, string>, payload: unknown = body) =>
    app.handle(
      new Request(`http://localhost/contracts/${id}/cancel`, {
        method: 'POST',
        headers: { 'content-type': 'application/json', ...headers },
        body: JSON.stringify(payload),
      }),
    )
  const as = (role: 'admin' | 'member', key = crypto.randomUUID()) => ({
    'x-user-id': userId,
    'x-user-role': role,
    'idempotency-key': key,
  })
  return { app, cancel, as, id: contract!.id }
}

test('an admin cancels an active contract', async () => {
  const { cancel, as, id } = await setup()
  const response = await cancel(id, as('admin'))
  expect(response.status).toBe(200)
  expect(await response.json()).toMatchObject({ id, status: 'cancelled', version: 1 })
})

test('a body that fails the contract is a 422 without a reason', async () => {
  const { cancel, as, id } = await setup()
  const response = await cancel(id, as('admin'), { ...body, reason: 'short' })
  expect(response.status).toBe(422)
  expect(await response.json()).not.toHaveProperty('reason')
})

test('no session is a 401', async () => {
  const { cancel, id } = await setup()
  const response = await cancel(id, { 'idempotency-key': crypto.randomUUID() })
  expect(response.status).toBe(401)
})

test('a member is a 403', async () => {
  const { cancel, as, id } = await setup()
  const response = await cancel(id, as('member'))
  expect(response.status).toBe(403)
  expect(await response.json()).toMatchObject({ reason: 'not-admin' })
})

test('an unknown contract is a 404', async () => {
  const { cancel, as } = await setup()
  expect((await cancel(crypto.randomUUID(), as('admin'))).status).toBe(404)
})

test('a stale version is a 409 version-conflict', async () => {
  const { cancel, as, id } = await setup()
  const response = await cancel(id, as('admin'), { ...body, expectedVersion: 7 })
  expect(response.status).toBe(409)
  expect(await response.json()).toMatchObject({ reason: 'version-conflict' })
})

test('a cancelled contract is a 422 contract-not-active', async () => {
  const { cancel, as, id } = await setup()
  await cancel(id, as('admin'))
  const response = await cancel(id, as('admin'))
  expect(response.status).toBe(422)
  expect(await response.json()).toMatchObject({ reason: 'contract-not-active' })
})

test('a key reused with another payload is a 422 idempotency-key-reused', async () => {
  const { cancel, as, id } = await setup()
  const key = crypto.randomUUID()
  await cancel(id, as('admin', key))
  const response = await cancel(id, as('admin', key), { ...body, reason: 'Another reason entirely' })
  expect(response.status).toBe(422)
  expect(await response.json()).toMatchObject({ reason: 'idempotency-key-reused' })
})

test('billing stops invoicing a cancelled contract', async () => {
  const { app, cancel, as, id } = await setup()
  const canInvoice = async () =>
    (await app.handle(new Request(`http://localhost/billing/contracts/${id}/can-invoice`))).json()
  expect(await canInvoice()).toEqual({ canInvoice: true })
  await cancel(id, as('admin'))
  expect(await canInvoice()).toEqual({ canInvoice: false })
})
```

## 10. Wiring in `app.ts`

Rules: `ARCH-APP-04`, `ARCH-11`. The one file that sees domain and infra: it
builds the stores, the ports and the use-cases and passes them in. The
entrypoint (`main.ts`) reads `env.ts` and calls `createApp` with
`createDatabase(env.DATABASE_URL)`. `App` is the type the client imports. The
port of § 12 is filled with a check of the status: a found contract is not
necessarily an active one.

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
    contractStatus: {
      isActive: async (id) => {
        const result = await contracts.getContract(id)
        return result.ok && result.value.status === 'active'
      },
    },
  })
  return new Elysia().use(contractsRoutes(contracts)).use(billingRoutes(billing))
}

export type App = ReturnType<typeof createApp>
```

## 11. Client call and its test

Rules: `ARCH-APP-06`, `ARCH-12`, `SCH-03`, `DF-MONO-07`, `ELYSIA-TYPE-10`,
`ELYSIA-TYPE-14`, `ELYSIA-TYPE-15`. One `treaty<App>` imports the API type only
(`import type`), sends the session cookie and keeps dates as text. The call in
`lib/` takes the body type from the contract (a type import) and translates the
answer with the encoding of `data-flow-bff.md` § 3: it narrows on `error.status`
and reads `error.value`, never `instanceof` or `message`. The key is created by
the caller at the submit. `features/core/refusals.ts` is the one file of
helpers (`forbiddenFrom`, `isVersionConflict`) written in that section.

`apps/admin/src/features/core/api/api-client.ts`:

```ts
import { treaty } from '@elysia/eden'
import type { App } from '@acme/api/app'
import { clientEnv } from '../../../client-env'

export const api = treaty<App>(clientEnv.VITE_API_URL, { parseDate: false, fetch: { credentials: 'include' } })
```

`apps/admin/src/features/contracts/lib/contracts-api.ts`:

```ts
import type { CancelContractBody } from '@acme/core-contracts/contract'
import { api } from '../../core/api/api-client'
import { forbiddenFrom, isVersionConflict } from '../../core/refusals'

export async function cancelContract(id: string, body: CancelContractBody, idempotencyKey: string) {
  const { data, error } = await api.contracts({ id }).cancel.post(body, {
    headers: { 'idempotency-key': idempotencyKey },
  })
  if (!error) return data
  if (error.status === 403) return forbiddenFrom(error.value)
  if (error.status === 404) return 'not-found' as const
  if (error.status === 409 && isVersionConflict(error.value)) return 'conflict' as const
  if (error.status === 422 && error.value.reason === 'contract-not-active') return 'contract-not-active' as const
  throw new Error(`cancelContract: ${error.status}`)
}
```

The test replaces the typed client and checks each row of the encoding
(`apps/admin/src/features/contracts/lib/contracts-api.test.ts`):

```ts
import { expect, mock, test } from 'bun:test'

let answer: unknown
mock.module('../../core/api/api-client', () => ({
  api: { contracts: () => ({ cancel: { post: async () => answer } }) },
}))
const { cancelContract } = await import('./contracts-api')

const call = (next: unknown) => {
  answer = next
  return cancelContract(crypto.randomUUID(), { reason: 'Customer asked to leave', expectedVersion: 0 }, crypto.randomUUID())
}
const failed = (status: number, reason?: string) => ({ data: null, error: { status, value: { status, reason } } })

test('a 2xx is the view', async () => {
  const view = { id: 'c1', status: 'cancelled' as const, cancelReason: 'x', version: 1 }
  expect(await call({ data: view, error: null })).toEqual(view)
})

test('the refusals become values', async () => {
  expect(await call(failed(403, 'not-admin'))).toEqual({ refusal: 'forbidden', reason: 'not-admin' })
  expect(await call(failed(404))).toBe('not-found')
  expect(await call(failed(409, 'version-conflict'))).toBe('conflict')
  expect(await call(failed(422, 'contract-not-active'))).toBe('contract-not-active')
})

test('everything else throws', async () => {
  for (const next of [failed(409, 'other'), failed(422), failed(422, 'idempotency-key-reused'), failed(500)]) {
    await expect(call(next)).rejects.toThrow('cancelContract')
  }
})
```

## 12. A port filled from another capability's door

Rules: `ARCH-05`, `ARCH-07`, `ARCH-08`. Billing needs to know whether a contract
is active. It declares the port it needs in its own gateways; `app.ts` (§ 10)
fills it from the contracts use-cases, the owner's door, not its tables.

`packages/core/billing/src/billing.gateways.ts`:

```ts
export interface ContractStatusPort {
  isActive(contractId: string): Promise<boolean>
}
```

## 13. The doors of the core package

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
