---
description: The canonical code of the elysia skill, one small Elysia 1.4 app and its Eden client (app chain, error plugin, auth plugin, route with Zod schemas, route tests, client call, TanStack query) and their tests, each section naming the ELYSIA-* rules it applies.
---

# Elysia examples

The shape of the code the skill writes and the review compares against, checked
on elysia 1.4.32, @elysia/eden 1.4.10, @elysia/openapi 1.4.17, @elysia/cors
1.4.3, @tanstack/query-core 5.108.4, zod 4.6.7 and typescript 5.9.3 with
`tsc --noEmit` and `bun test`. The app is one resource, invoices, behind a
session. Names (`invoices`, `x-user-id`) are placeholders; the structure is what
write mode copies. The session header is a placeholder for the project's
session. A project file that differs wins (step 1 of the skill); a departure the
project's docs require goes under `Open`. For the capability layout around the
routes (use-case, store, refusal map) see
[mono-write examples](../../mono-write/references/examples.md) §§ 8-11, whose
session, route and client call this file agrees with.

## Contents

1. The app chain and its environment
2. Errors
3. Auth plugin and its test
4. A route with Zod schemas and its tests
5. Eden client, error narrowing and the TanStack query
6. Client tests with no network

## 1. The app chain and its environment

Rules: `ELYSIA-APP-01`, `ELYSIA-APP-05`, `ELYSIA-APP-07`, `ELYSIA-APP-09`,
`ELYSIA-CORE-01`, `ELYSIA-LIFE-12`, `ELYSIA-TYPE-07`, `ELYSIA-TYPE-19`. The app
is one unbroken chain that ends in the exported `App`; the error plugin is first,
so it covers every route after it. Variables come from the `env` of `elysia`,
parsed once at startup, so a missing one stops the process (a secret such as
`cookie.secrets` joins the same schema). `cors` names the one web origin. The
OpenAPI plugin is off in production, and Zod 4 maps with `io: 'input'`.
`bun test` loads `.env.test`.

`src/env.ts`:

```ts
import { env } from 'elysia'
import { z } from 'zod'

export const settings = z
  .object({
    NODE_ENV: z.enum(['development', 'test', 'production']).default('development'),
    WEB_ORIGIN: z.url(),
  })
  .parse(env)
```

`.env.test`:

```env
NODE_ENV=test
WEB_ORIGIN=https://app.example.com
```

`src/app.ts`:

```ts
import { cors } from '@elysia/cors'
import { openapi } from '@elysia/openapi'
import { Elysia } from 'elysia'
import { z } from 'zod'
import { settings } from './env'
import { invoices } from './invoices'
import { problems } from './problems'

export const app = new Elysia()
  .use(problems)
  .use(cors({ origin: settings.WEB_ORIGIN, credentials: true }))
  .use(
    openapi({
      enabled: settings.NODE_ENV !== 'production',
      mapJsonSchema: { zod: (schema: z.ZodType) => z.toJSONSchema(schema, { io: 'input' }) },
    }),
  )
  .use(invoices)

export type App = typeof app
```

## 2. Errors

Rules: `ELYSIA-CORE-01`, `ELYSIA-CORE-07`, `ELYSIA-CORE-08`, `ELYSIA-LIFE-09`.
The `onError` of a `global` plugin gives validation and unknown routes a problem
body of the shape the routes declare. An `UNKNOWN` error is logged and answered
generically, without its `message`. A recurring domain error would join this
plugin through `.error({...})`; this app has none.

`src/problem.ts` (the body every error status carries):

```ts
import { z } from 'zod'

export const problemSchema = z.object({
  type: z.string(),
  title: z.string(),
  status: z.number().int(),
  reason: z.string().optional(),
})

export type Problem = z.infer<typeof problemSchema>
```

`src/problems.ts`:

```ts
import { Elysia } from 'elysia'
import type { Problem } from './problem'

const invalid: Problem = { type: 'invalid-request', title: 'The request is not valid', status: 422 }
const notFound: Problem = { type: 'not-found', title: 'Not found', status: 404 }
const unexpected: Problem = { type: 'unexpected', title: 'Something went wrong', status: 500 }

export const problems = new Elysia({ name: 'problems' }).onError({ as: 'global' }, ({ code, error, status }) => {
  if (code === 'VALIDATION') return status(422, invalid)
  if (code === 'NOT_FOUND') return status(404, notFound)
  if (code === 'UNKNOWN') {
    console.error(error)
    return status(500, unexpected)
  }
})
```

`src/problems.test.ts`:

```ts
import { expect, test } from 'bun:test'
import { Elysia } from 'elysia'
import { problems } from './problems'

const app = new Elysia().use(problems).get('/boom', () => {
  throw new Error('password=hunter2')
})

test('an unknown error is answered generically', async () => {
  const response = await app.handle(new Request('http://localhost/boom'))
  const text = await response.text()
  expect(response.status).toBe(500)
  expect(text).not.toContain('hunter2')
  expect(JSON.parse(text)).toMatchObject({ type: 'unexpected' })
})

test('an unknown route is a 404 problem', async () => {
  const response = await app.handle(new Request('http://localhost/missing'))
  expect(response.status).toBe(404)
  expect(await response.json()).toMatchObject({ type: 'not-found' })
})
```

## 3. Auth plugin and its test

Rules: `ELYSIA-LIFE-01`, `ELYSIA-LIFE-02`, `ELYSIA-LIFE-03`, `ELYSIA-LIFE-08`,
`ELYSIA-CORE-03`, `ELYSIA-CORE-09`. A named plugin resolves the user (with
`resolve`, not `derive`), scoped to the app that uses it, and returns `status(401, problem)`.
The session is read from `request.headers`: when a route declares a `headers`
schema, `resolve` receives the declared headers alone, so a header read from the
context is `undefined` on that route (verified on 1.4.32: the same plugin
returned `{"seen":null}` for a route that declared `accept-language` and nothing else). The
test mounts the plugin on a route of a consuming app, one that declares other
headers, and proves the refusal and the read.

`src/auth.ts`:

```ts
import { Elysia } from 'elysia'
import type { Problem } from './problem'

const unauthenticated: Problem = { type: 'unauthenticated', title: 'Sign in to continue', status: 401 }

export const auth = new Elysia({ name: 'auth' }).resolve({ as: 'scoped' }, ({ request, status }) => {
  const userId = request.headers.get('x-user-id')
  if (!userId) return status(401, unauthenticated)
  return { userId }
})
```

`src/auth.test.ts`:

```ts
import { expect, test } from 'bun:test'
import { Elysia } from 'elysia'
import { z } from 'zod'
import { auth } from './auth'
import { problemSchema } from './problem'

const consumer = new Elysia().use(auth).get('/me', ({ userId }) => ({ userId }), {
  headers: z.object({ 'accept-language': z.string().optional() }),
  response: { 200: z.object({ userId: z.string() }), 401: problemSchema },
})

const get = (headers: Record<string, string>) => consumer.handle(new Request('http://localhost/me', { headers }))

test('a route of the consuming app is refused without a session', async () => {
  const response = await get({})
  expect(response.status).toBe(401)
  expect(await response.json()).toMatchObject({ type: 'unauthenticated' })
})

test('the session header is read although the route declares other headers', async () => {
  const response = await get({ 'x-user-id': 'u1', 'accept-language': 'pt-BR' })
  expect(response.status).toBe(200)
  expect(await response.json()).toEqual({ userId: 'u1' })
})
```

## 4. A route with Zod schemas and its tests

Rules: `ELYSIA-CORE-02`, `ELYSIA-CORE-03`, `ELYSIA-CORE-04`, `ELYSIA-CORE-09`,
`ELYSIA-TYPE-03`, `ELYSIA-TYPE-04`, `ELYSIA-TYPE-06`, `ELYSIA-TYPE-13`. Inline
handlers destructure what they use. Header names are lowercase, the body is
strict and carries a number as a number (no coercion), `query` and `params`
coerce text, and `response` is a map by status that lists `401` and `422`. The
handler answers with `return status(201, ...)`. The list declares an envelope
with `items`, `total` and `hasMore`. The tests go through `app.handle` and cover
the accepted case, a `422`, a `401`, the second page, the spec and the CORS
origin.

`src/invoices.ts`:

```ts
import { Elysia } from 'elysia'
import { z } from 'zod'
import { auth } from './auth'
import { problemSchema } from './problem'

const invoice = z.object({
  id: z.uuid(),
  ownerId: z.string(),
  amount: z.number().int().positive(),
  issuedAt: z.iso.datetime(),
})
const invoicePage = z.object({
  items: z.array(invoice),
  total: z.number().int().nonnegative(),
  hasMore: z.boolean(),
})

const pageSize = 2
const rows: z.infer<typeof invoice>[] = []

export const invoices = new Elysia({ prefix: '/invoices' })
  .use(auth)
  .get(
    '/',
    ({ query, userId }) => {
      const mine = rows.filter((row) => row.ownerId === userId)
      const start = (query.page - 1) * pageSize
      return { items: mine.slice(start, start + pageSize), total: mine.length, hasMore: start + pageSize < mine.length }
    },
    {
      query: z.object({ page: z.coerce.number().int().min(1).default(1) }),
      response: { 200: invoicePage, 401: problemSchema, 422: problemSchema },
    },
  )
  .post(
    '/',
    ({ body, userId, status }) => {
      const created = { id: crypto.randomUUID(), ownerId: userId, amount: body.amount, issuedAt: new Date().toISOString() }
      rows.push(created)
      return status(201, created)
    },
    {
      headers: z.object({ 'idempotency-key': z.uuid() }),
      body: z.strictObject({ amount: z.number().int().positive() }),
      response: { 201: invoice, 401: problemSchema, 422: problemSchema },
    },
  )
```

`src/invoices.test.ts`:

```ts
import { expect, test } from 'bun:test'
import { app } from './app'

const send = (path: string, init: { method?: string; headers?: Record<string, string>; body?: unknown } = {}) =>
  app.handle(
    new Request(`http://localhost${path}`, {
      method: init.method ?? 'GET',
      headers: { 'content-type': 'application/json', ...init.headers },
      body: init.body === undefined ? undefined : JSON.stringify(init.body),
    }),
  )

const create = (userId: string, body: unknown, key = crypto.randomUUID()) =>
  send('/invoices', { method: 'POST', headers: { 'x-user-id': userId, 'idempotency-key': key }, body })

test('a signed-in user creates an invoice', async () => {
  const response = await create(crypto.randomUUID(), { amount: 1500 })
  expect(response.status).toBe(201)
  expect(await response.json()).toMatchObject({ amount: 1500 })
})

test('a body that fails the schema is a 422 problem', async () => {
  const response = await create(crypto.randomUUID(), { amount: -1, extra: true })
  expect(response.status).toBe(422)
  expect(await response.json()).toEqual({ type: 'invalid-request', title: 'The request is not valid', status: 422 })
})

test('no session is a 401', async () => {
  const response = await send('/invoices', { method: 'POST', headers: { 'idempotency-key': crypto.randomUUID() }, body: { amount: 1 } })
  expect(response.status).toBe(401)
})

test('a list is a page envelope', async () => {
  const userId = crypto.randomUUID()
  for (const amount of [100, 200, 300]) await create(userId, { amount })
  const first = await (await send('/invoices?page=1', { headers: { 'x-user-id': userId } })).json()
  const second = await (await send('/invoices?page=2', { headers: { 'x-user-id': userId } })).json()
  expect(first).toMatchObject({ total: 3, hasMore: true })
  expect(first.items).toHaveLength(2)
  expect(second).toMatchObject({ total: 3, hasMore: false })
  expect(second.items).toHaveLength(1)
})

test('a page below 1 is a 422', async () => {
  expect((await send('/invoices?page=0', { headers: { 'x-user-id': 'u1' } })).status).toBe(422)
})

test('the spec lists the route schemas', async () => {
  const spec = await (await send('/openapi/json')).json()
  expect(spec.paths['/invoices/'].post.requestBody).toBeDefined()
})

test('cors answers the configured origin', async () => {
  const response = await send('/invoices', { headers: { origin: 'https://app.example.com', 'x-user-id': 'u1' } })
  expect(response.headers.get('access-control-allow-origin')).toBe('https://app.example.com')
})
```

## 5. Eden client, error narrowing and the TanStack query

Rules: `ELYSIA-TYPE-08`, `ELYSIA-TYPE-09`, `ELYSIA-TYPE-10`, `ELYSIA-TYPE-14`,
`ELYSIA-TYPE-15`, `ELYSIA-TYPE-16`. The client imports `App` with `import type`,
sets `parseDate: false` and sends cookies. A call checks `error` before `data`,
narrows on `error.status` (a `422` branch because the route has a schema) and
reads `error.value`, not `instanceof` or `message`. Once every declared status
is handled, `error` has the empty type, and `throw error` keeps the status of an
undeclared one. A `queryFn` throws on `error`, so the query fails instead of
succeeding with `null` data, and `retry` accepts a status of 500 or more alone.
`@tanstack/query-core` is the cached package; with `@tanstack/react-query` the
same object goes to `queryOptions` or `useQuery`.

`src/client.ts`:

```ts
import { treaty } from '@elysia/eden'
import type { App } from './app'

export const createApi = (domain: string) => treaty<App>(domain, { parseDate: false, fetch: { credentials: 'include' } })
export type Api = ReturnType<typeof createApi>

export async function createInvoice(api: Api, amount: number, idempotencyKey: string) {
  const { data, error } = await api.invoices.post({ amount }, { headers: { 'idempotency-key': idempotencyKey } })
  if (!error) return data
  if (error.status === 401) return 'unauthenticated' as const
  if (error.status === 422) return { refusal: 'invalid' as const, title: error.value.title }
  throw error
}

export async function listInvoices(api: Api, page: number) {
  const { data, error } = await api.invoices.get({ query: { page } })
  if (error) throw error
  return data
}

const isServerError = (error: unknown) =>
  typeof error === 'object' && error !== null && 'status' in error && typeof error.status === 'number' && error.status >= 500

export const invoicesQuery = (api: Api, page: number) => ({
  queryKey: ['invoices', page] as const,
  queryFn: () => listInvoices(api, page),
  retry: (failureCount: number, error: unknown) => failureCount < 3 && isServerError(error),
})
```

## 6. Client tests with no network

Rules: `ELYSIA-CORE-09`, `ELYSIA-TYPE-15`, `ELYSIA-TYPE-16`. `treaty(app)` calls
the instance directly, so the typed client is tested against the real routes
with no server listening. The session header goes through the Treaty config.

`src/client.test.ts`:

```ts
import { expect, test } from 'bun:test'
import { QueryClient } from '@tanstack/query-core'
import { treaty } from '@elysia/eden'
import { app } from './app'
import { createInvoice, invoicesQuery } from './client'

const signedIn = treaty(app, { headers: { 'x-user-id': crypto.randomUUID() } })
const anonymous = treaty(app)

test('a created invoice comes back typed', async () => {
  const created = await createInvoice(signedIn, 1500, crypto.randomUUID())
  expect(created).toMatchObject({ amount: 1500 })
})

test('a 401 and a 422 become values', async () => {
  expect(await createInvoice(anonymous, 1500, crypto.randomUUID())).toBe('unauthenticated')
  expect(await createInvoice(signedIn, -1, crypto.randomUUID())).toEqual({
    refusal: 'invalid',
    title: 'The request is not valid',
  })
})

test('the query throws on error instead of succeeding with null data', async () => {
  const client = new QueryClient()
  await expect(client.fetchQuery(invoicesQuery(anonymous, 1))).rejects.toMatchObject({ status: 401 })
  const page = await client.fetchQuery(invoicesQuery(signedIn, 1))
  expect(page).toMatchObject({ total: expect.any(Number), hasMore: expect.any(Boolean) })
})

test('server errors are retried and client errors are not', () => {
  const { retry } = invoicesQuery(anonymous, 1)
  expect(retry(0, { status: 401 })).toBe(false)
  expect(retry(0, { status: 503 })).toBe(true)
  expect(retry(3, { status: 503 })).toBe(false)
})
```
