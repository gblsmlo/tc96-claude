---
description: "Templates of the data layer of a TanStack Start feature: the functions/ pair and the browser-only file, and lib/ query options, mutation options and pure functions."
docs:
  - https://tanstack.com/start/latest/docs/framework/react/guide/server-functions
---

# Templates: data

How the api reaches the screen. Placeholders and shapes are in [templates.md](templates.md).

## `functions/` — the pair, and the browser's piece (L, D, A, G)

The suffix says where the code runs; the rules and the proof are in [layers.md](layers.md#functions-three-suffixes-one-folder).

### `<c>.server.ts` — the calls to `apps/api`, server only

Every call returns an `Outcome`: `{ ok: true, value }`, or `{ ok: false, error }` for an expected failure (403 with its reason, 404, 409, 422); anything else throws. The translation is the platform feature's, never written here ([errors.md](errors.md)):

```ts
// features/invoices/functions/invoices.server.ts
import type { ListInvoicesQuery, UpdateInvoiceBody } from '@tc96/invoices/contract'
import { createApiClient } from '../../core'
import { settle } from '../../error'

/** The page, or the refusal: a 403 with its reason. Any other failure throws, for the route's error page. */
export async function listInvoices(query: ListInvoicesQuery) {
  return settle(await createApiClient().invoices.get({ query }))
}

/** One invoice, or the refusal: `not-found` answers an invoice of another organization too. */
export async function getInvoice(id: number) {
  return settle(await createApiClient().invoices({ id }).get())
}

/** The updated invoice, or the refusal. Any other failure throws. */
export async function updateInvoice({ id, patch }: { id: number; patch: UpdateInvoiceBody }) {
  return settle(await createApiClient().invoices({ id }).patch(patch))
}
```

When several calls make one answer, the first refusal wins: `if (a.error) return failureOf(a.error)`, then `return succeeded({ … })` ([errors.md](errors.md#how-a-capability-plugs-in)).

`createApiClient` lives in `features/core/api/api-client.ts`; `settle`, `failureOf`, `succeeded`, `mapOutcome`, `Outcome`, `NoPermission` and the error pages live in `features/error/`; each is imported through its feature's `index.ts`, never by a deep path and never copied. The client keeps no suffix: `createServerOnlyFn` makes it safe in the core barrel, which the browser also imports.

A non-Eden call (an auth route, a header relay) takes the request and the env inside the function, never at module load:

```ts
// features/<c>/functions/<c>.server.ts
import { serverEnv } from '../../../server/env'

export async function doOnApi(request: Request) {
  const { API_URL } = serverEnv()
  // build the upstream Request from the visitor's headers, call it with a timeout, translate the answer
}
```

### `<c>.functions.ts` — the server functions, the browser's door

One `createServerFn` per function of the `.server.ts`. `.validator()` is the method of the current TanStack Start docs (its Server Functions guide); a server function is a public endpoint, so it validates its own input with the contract's schema.

```ts
// features/invoices/functions/invoices.functions.ts
import { createServerFn } from '@tanstack/react-start'
import { listInvoicesQuery, updateInvoiceBody } from '@tc96/invoices/contract'
import { z } from 'zod'
import { getInvoice, listInvoices, updateInvoice } from './invoices.server'

export const listInvoicesFn = createServerFn({ method: 'GET' })
  .validator(listInvoicesQuery)
  .handler(async ({ data }) => listInvoices(data))

export const getInvoiceFn = createServerFn({ method: 'GET' })
  .validator(z.object({ id: z.number().int().positive() }))
  .handler(async ({ data }) => getInvoice(data.id))

const updateInvoiceInput = z.object({ id: z.number().int().positive(), patch: updateInvoiceBody })

export const updateInvoiceFn = createServerFn({ method: 'POST' })
  .validator(updateInvoiceInput)
  .handler(async ({ data }) => updateInvoice(data))
```

The `.server.ts` import is used only inside the handlers, so the browser build drops it; a function of the `.server.ts` referenced outside a handler would keep it alive and fail the build.

An action that ends in headers (A, G) sets them here, never in the `.server.ts`:

```ts
// features/<c>/functions/<c>.functions.ts
import { createServerFn } from '@tanstack/react-start'
import { getRequest, setResponseHeader } from '@tanstack/react-start/server'
import { doOnApi } from './<c>.server'

export const doFn = createServerFn({ method: 'POST' }).handler(async () => {
  setResponseHeader('cache-control', 'no-store')
  const cookies = await doOnApi(getRequest())
  if (cookies.length > 0) setResponseHeader('set-cookie', cookies)
})
```

### `<c>.client.ts` — the browser's own code, only when the feature has it

```ts
// features/invoices/functions/invoices.client.ts
const DRAFT_KEY = 'invoices:create-draft'

export const readCreateDraft = () => window.localStorage.getItem(DRAFT_KEY) ?? ''
export const writeCreateDraft = (title: string) => window.localStorage.setItem(DRAFT_KEY, title)
```

It is read through `createClientOnlyFn`, in the file that needs it; the server build drops the import, since only the callback refers to it:

```ts
// features/invoices/components/invoice-create-form.tsx (the parts that touch the draft)
import { createClientOnlyFn } from '@tanstack/react-start'
import { readCreateDraft, writeCreateDraft } from '../functions/invoices.client'

const readDraft = createClientOnlyFn(() => readCreateDraft())
const saveDraft = createClientOnlyFn((title: string) => writeCreateDraft(title))
// call them from an effect or a handler, never during render: the server render has no `window`
```


## `lib/` — the query options, the mutation options and the pure functions (L, D, G)

One key and one server function per read, shared by the loader and the route page. Every read sits under `all`, the key a mutation invalidates; the key carries every value that changes the answer.

```ts
// features/invoices/lib/invoices-queries.ts
import { queryOptions } from '@tanstack/react-query'
import type { ListInvoicesQuery } from '@tc96/invoices/contract'
import { getInvoiceFn, listInvoicesFn } from '../functions/invoices.functions'

export const invoicesQueries = {
  all: ['invoices'] as const,
  list: (search: ListInvoicesQuery) =>
    queryOptions({ queryKey: ['invoices', 'list', search], queryFn: () => listInvoicesFn({ data: search }) }),
  detail: (id: number) =>
    queryOptions({ queryKey: ['invoices', 'detail', id], queryFn: () => getInvoiceFn({ data: { id } }) }),
}
```

One `mutationOptions` per write. `onSuccess` receives the mutation's `client` in its context, so the invalidation lives here and not in each component; it returns the promise, so the mutation stays pending until the read is back. An expected refusal (`!result.ok`) invalidates nothing:

```ts
// features/invoices/lib/invoices-mutations.ts
import { mutationOptions } from '@tanstack/react-query'
import type { CreateInvoiceBody, UpdateInvoiceBody } from '@tc96/invoices/contract'
import { createInvoiceFn, updateInvoiceFn } from '../functions/invoices.functions'
import { invoicesQueries } from './invoices-queries'

export const invoicesMutations = {
  create: mutationOptions({
    mutationKey: ['invoices', 'create'],
    mutationFn: (body: CreateInvoiceBody) => createInvoiceFn({ data: body }),
    onSuccess: (result, _body, _onMutateResult, { client }) =>
      result.ok ? client.invalidateQueries({ queryKey: invoicesQueries.all }) : undefined,
  }),
  update: mutationOptions({
    mutationKey: ['invoices', 'update'],
    mutationFn: (input: { id: number; patch: UpdateInvoiceBody }) => updateInvoiceFn({ data: input }),
    onSuccess: (result, _input, _onMutateResult, { client }) =>
      result.ok ? client.invalidateQueries({ queryKey: invoicesQueries.all }) : undefined,
  }),
}
```

The id of the URL, read once for the loader and the route page:

```ts
// features/invoices/lib/invoice-id.ts
/** The invoice id of a URL segment, or `null` when it is not a positive integer: not found, without a call. */
export function parseInvoiceId(segment: string) {
  const id = Number(segment)
  return Number.isSafeInteger(id) && id > 0 ? id : null
}
```
