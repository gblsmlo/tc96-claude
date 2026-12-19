---
description: "Templates of the tests of a TanStack Start feature: one test per layer created, what each asserts."
---

# Templates: tests

Placeholders and shapes are in [templates.md](templates.md).

## Tests

`apps/admin/test/invoices.test.ts` — the `.server.ts` functions as the server runs them (`bun test` does not run the Vite build, so a test may import a `.server.ts`):

```ts
import { afterEach, describe, expect, spyOn, test } from 'bun:test'
import { getInvoice, listInvoices } from '../src/features/invoices/functions/invoices.server'
import { inRequest, visitorRequest } from './start-request'

const cookie = 'better-auth.session_token=abc'
// Bun's `typeof fetch` also carries `preconnect`, which a test double does not need.
const answering = (response: () => Response) =>
  spyOn(globalThis, 'fetch').mockImplementation((async () => response()) as unknown as typeof fetch)
const asVisitor = <T>(run: () => Promise<T>) => inRequest(visitorRequest(cookie), run)

afterEach(() => {
  ;(globalThis.fetch as unknown as { mockRestore?: () => void }).mockRestore?.()
})

const noWorkspace = () =>
  Response.json(
    { type: 'about:blank', title: 'No active workspace', status: 403, reason: 'no-workspace', detail: 'No active workspace' },
    { status: 403 },
  )
const failing = () => Response.json({ type: 'about:blank', title: 'Internal server error', status: 500 }, { status: 500 })

describe('listInvoices', () => {
  test('returns the page', async () => {
    answering(() => Response.json({ items: [], total: 0, hasMore: false }))
    expect(await asVisitor(() => listInvoices({ limit: 20, offset: 0 }))).toMatchObject({ ok: true, value: { total: 0 } })
  })

  test('keeps a 403 as the refusal, with its reason', async () => {
    answering(noWorkspace)
    expect(await asVisitor(() => listInvoices({ limit: 20, offset: 0 }))).toEqual({
      ok: false,
      error: { kind: 'forbidden', reason: 'no-workspace' },
    })
  })

  test('throws any other error', async () => {
    answering(failing)
    await expect(asVisitor(() => listInvoices({ limit: 20, offset: 0 }))).rejects.toBeDefined()
  })
})

describe('getInvoice', () => {
  test('keeps a 404 as the refusal', async () => {
    answering(() => Response.json({ type: 'about:blank', title: 'Not Found', status: 404 }, { status: 404 }))
    expect(await asVisitor(() => getInvoice(9))).toEqual({ ok: false, error: { kind: 'not-found' } })
  })
})
```

One rule per test: a title with "and" is two tests, so each maps to one scenario.

`apps/admin/test/invoices-lib.test.ts` — the query keys, what each write invalidates, and the pure functions:

```ts
import { describe, expect, spyOn, test } from 'bun:test'
import { QueryClient } from '@tanstack/react-query'
import { parseInvoiceId } from '../src/features/invoices/lib/invoice-id'
import { invoicesMutations } from '../src/features/invoices/lib/invoices-mutations'
import { invoicesQueries } from '../src/features/invoices/lib/invoices-queries'

describe('parseInvoiceId', () => {
  test('reads a positive integer', () => {
    expect(parseInvoiceId('7')).toBe(7)
  })

  test.each(['abc', '0', '-1', '1.5', ''])('is null for %p', (segment) => {
    expect(parseInvoiceId(segment)).toBeNull()
  })
})

describe('invoicesQueries', () => {
  test('a list key carries the page, so another page is another entry', () => {
    expect([...invoicesQueries.list({ limit: 20, offset: 20 }).queryKey]).toEqual(['invoices', 'list', { limit: 20, offset: 20 }])
  })

  test('every read sits under the key a mutation invalidates', () => {
    expect(invoicesQueries.detail(1).queryKey[0]).toBe(invoicesQueries.all[0])
  })
})

const patch = { id: 1, patch: { title: 'Abril' } }

// Runs a mutation's `onSuccess` with a client whose invalidation is observed.
const afterSaving = async (options: { onSuccess?: unknown }, result: unknown, variables: unknown) => {
  const client = new QueryClient()
  const invalidate = spyOn(client, 'invalidateQueries')
  await (options.onSuccess as (...args: unknown[]) => unknown)?.(result, variables, undefined, { client })
  return invalidate
}

describe('invoicesMutations', () => {
  test('a saved change invalidates every invoices read', async () => {
    const invalidate = await afterSaving(invoicesMutations.update, { ok: true, value: { id: 1, title: 'Abril' } }, patch)
    expect(invalidate).toHaveBeenCalledWith({ queryKey: invoicesQueries.all })
  })

  test('a refusal invalidates nothing', async () => {
    const refused = { ok: false, error: { kind: 'forbidden', reason: 'missing-permission' } }
    expect(await afterSaving(invoicesMutations.update, refused, patch)).not.toHaveBeenCalled()
  })
})
```

The app's page test file renders each page of a state inside a bare router and a `QueryClientProvider` (the forms and the error page's retry use the client). A repository with its own render helper uses it instead (for example `renderInRouter` of `test/support/router`, which mounts the DOM); the helper below is the fallback. Add one `describe` per page:

```tsx
const inRouter = (page: ReactNode) => {
  const router = createRouter({ routeTree: createRootRoute(), history: createMemoryHistory() })
  return renderToStaticMarkup(
    <QueryClientProvider client={new QueryClient()}>
      <RouterContextProvider router={router}>{page}</RouterContextProvider>
    </QueryClientProvider>,
  )
}

describe('InvoicesPage', () => {
  test('lists the invoices under the title, each linking to its own screen', () => {
    const html = inRouter(<InvoicesPage page={page([invoice(1, 'Março')])} search={{ limit: 20, offset: 0 }} />)
    expect(html).toContain('>Faturas</h1>')
    expect(html).toContain('href="/invoices/1"')
  })

  test('is the empty page when the organization has none', () => {
    expect(inRouter(<InvoicesPage page={page([])} search={{ limit: 20, offset: 0 }} />)).toContain('data-testid="invoices-empty"')
  })
})
```

The route pages (`*-route-page.tsx`) read the router and the cache; they are proved by the journey, not by a render test.
