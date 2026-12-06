# Templates

Written from `features/tasks/` of tc96-mono, renamed to a capability `invoices` / `invoice`. Replace `@tc96/` with the repository's scope, `PageFrame` with the frame the repository's other pages render in (this skill does not choose it), `invoices` / `invoice` / `Invoices` / `Invoice` with the capability, and the vocabulary's words with the product's. The domain package (`@tc96/invoices/contract`) and the api routes (`/invoices`) must already exist: the client imports their schemas and types, it never writes its own.

Each section names the shape that needs it: **L** list and detail, **D** detail and edit, **A** action only, **G** guard or session.

## `api/` — one plain function per api call (L, D, A, G)

A read returns the value, `null` on 404, `Forbidden` on 403, and throws anything else:

```ts
// features/invoices/api/get-invoice.ts
import { createApiClient } from '../../core/api/api-client'
import { forbiddenFrom } from '../../core/api/forbidden'

/**
 * One invoice of the active organization: the invoice, `null` when the api answers 404 (an unknown id, or an invoice
 * of another organization), or `Forbidden` on a 403. Any other failure throws, for the route's error screen.
 */
export async function getInvoice(id: number) {
  const { data: invoice, error } = await createApiClient().invoices({ id }).get()
  if (error?.status === 404) return null
  if (error?.status === 403) return forbiddenFrom(error.value)
  if (error) throw error
  return invoice
}
```

A list takes the contract's query type:

```ts
// features/invoices/api/list-invoices.ts
import type { ListInvoicesQuery } from '@tc96/invoices/contract'
import { createApiClient } from '../../core/api/api-client'
import { forbiddenFrom } from '../../core/api/forbidden'

/** The page, or `Forbidden` when the api answers 403; any other failure throws. */
export async function listInvoices(query: ListInvoicesQuery) {
  const { data: page, error } = await createApiClient().invoices.get({ query })
  if (error?.status === 403) return forbiddenFrom(error.value)
  if (error) throw error
  return page
}
```

A write returns `'not-found'` on 404, since `null` could be a valid answer:

```ts
// features/invoices/api/update-invoice.ts
import type { UpdateInvoiceBody } from '@tc96/invoices/contract'
import { createApiClient } from '../../core/api/api-client'
import { forbiddenFrom } from '../../core/api/forbidden'

/** The updated invoice, `'not-found'` on a 404, `Forbidden` on a 403. Any other failure throws. */
export async function updateInvoice({ id, patch }: { id: number; patch: UpdateInvoiceBody }) {
  const { data: invoice, error } = await createApiClient().invoices({ id }).patch(patch)
  if (error?.status === 404) return 'not-found' as const
  if (error?.status === 403) return forbiddenFrom(error.value)
  if (error) throw error
  return invoice
}
```

`createApiClient` is the app's one typed client, in `features/core/api/api-client.ts`. `forbiddenFrom`, `isForbidden`, `Forbidden`, `ForbiddenReason` and `NoPermission` live where the repository keeps its 403 reader (`features/core/api/` beside the client, when it has one); import them from there, do not copy them. A repository whose api answers a 403 by throwing has no reader: the `api/` function throws and the route's error page shows it.

A non-Eden call (an auth route, a header relay) takes the request and the env inside the function, never at module load:

```ts
// features/<c>/api/<verb>.ts
import { serverEnv } from '../../../env'

export async function doOnApi(request: Request) {
  const { API_URL } = serverEnv()
  // build the upstream Request from the visitor's headers, call it with a timeout, translate the answer
}
```

## `server/` — one server function per `api/` function (L, D, A, G)

```ts
// features/invoices/server/list-invoices.ts
import { createServerFn } from '@tanstack/react-start'
import { listInvoicesQuery } from '@tc96/invoices/contract'
import { listInvoices } from '../api/list-invoices'

/**
 * One page of the active organization's invoices, for the `/invoices` route's loader. A server function is a public
 * endpoint, so it validates its own input with the contract's schema, the same one the api validates with.
 */
export const listInvoicesFn = createServerFn({ method: 'GET' })
  .validator(listInvoicesQuery)
  .handler(async ({ data }) => listInvoices(data))
```

```ts
// features/invoices/server/get-invoice.ts
import { createServerFn } from '@tanstack/react-start'
import { z } from 'zod'
import { getInvoice } from '../api/get-invoice'

export const getInvoiceFn = createServerFn({ method: 'GET' })
  .validator(z.object({ id: z.number().int().positive() }))
  .handler(async ({ data }) => getInvoice(data.id))
```

```ts
// features/invoices/server/update-invoice.ts
import { createServerFn } from '@tanstack/react-start'
import { updateInvoiceBody } from '@tc96/invoices/contract'
import { z } from 'zod'
import { updateInvoice } from '../api/update-invoice'

const updateInvoiceInput = z.object({ id: z.number().int().positive(), patch: updateInvoiceBody })

export const updateInvoiceFn = createServerFn({ method: 'POST' })
  .validator(updateInvoiceInput)
  .handler(async ({ data }) => updateInvoice(data))
```

An action that ends in headers (A, G) sets them here, never in `api/`:

```ts
// features/<c>/server/<verb>.ts
import { createServerFn } from '@tanstack/react-start'
import { getRequest, setResponseHeader } from '@tanstack/react-start/server'
import { doOnApi } from '../api/<verb>'

export const doFn = createServerFn({ method: 'POST' }).handler(async () => {
  setResponseHeader('cache-control', 'no-store')
  const cookies = await doOnApi(getRequest())
  if (cookies.length > 0) setResponseHeader('set-cookie', cookies)
})
```

## `vocabulary.ts` of the feature, and the section (L, D, A, G)

Every word of the capability's screens lives in the feature, at its root beside `index.ts`:

```ts
// features/invoices/vocabulary.ts
/** The words of the invoices screens, in pt-BR. */
export const invoicesVocabulary = {
  title: 'Faturas',
  description: 'As faturas da sua organização.',
  total: (count: number) => (count === 1 ? '1 fatura' : `${count} faturas`),
  previous: 'Anterior',
  next: 'Próxima',
  back: 'Voltar para as faturas',
  create: { label: 'Nova fatura', hint: '…', submit: 'Criar fatura', done: 'Fatura criada.', failed: '…' },
  empty: { title: 'Nenhuma fatura ainda', description: 'Crie a primeira fatura da sua organização.' },
  forbidden: 'Você não tem permissão para ver as faturas desta organização.',
  subject: 'ver as faturas',
  notFound: 'Esta fatura não existe ou não pertence à sua organização.',
  failed: 'Não foi possível carregar as faturas. Tente de novo.',
} as const
```

The app's `src/config/vocabulary.ts` keeps only the words the shell and features share (`shell`, `navigation`, `access`); the capability adds its section's label there, since the shell draws it:

```ts
// config/vocabulary.ts, inside `vocabulary.navigation`
    invoices: 'Faturas',
```

```ts
// features/shell/navigation.tsx, in the sections of the sidebar
  { to: '/invoices', title: vocabulary.navigation.invoices },
```

The shell feature owns the app's frame and its navigation; the capability adds one entry and nothing else there.

The feature's vocabulary is private: it is not exported from `index.ts`, and a test imports it by path.

## `route/` — one page per state, the search and the route page (L, D, G)

`PageFrame` stands for the frame the repository's other pages render in (a title, the main area); read it from an existing feature and import it from where they do.

The error page, the one way out of each failure:

```tsx
// features/invoices/route/invoice-error-page.tsx
import { Link, useRouter } from '@tanstack/react-router'
import { Button } from '@tc96/ui/button'
import { vocabulary } from '../../../config/vocabulary'
import { type ForbiddenReason, NoPermission } from '../../core/api/forbidden'
import { invoicesVocabulary } from '../vocabulary'

export type InvoicesFailure = ForbiddenReason | 'not-found' | 'failed'

const isForbiddenReason = (failure: InvoicesFailure): failure is ForbiddenReason =>
  failure === 'no-organization' || failure === 'missing-permission' || failure === 'unknown'

/**
 * The screen of an invoices request that gave nothing to show: a 403 says why, an invoice that is not of the
 * organization leads back to the list, a failure of the api offers to try again.
 */
export function InvoiceErrorPage({ failure }: { failure: InvoicesFailure }) {
  const router = useRouter()
  const reload = () => void router.invalidate()

  if (isForbiddenReason(failure)) {
    return (
      <PageFrame title={vocabulary.access.title}>
        <NoPermission
          onCheckAgain={reload}
          reason={failure}
          statement={invoicesVocabulary.forbidden}
          subject={invoicesVocabulary.subject}
        />
      </PageFrame>
    )
  }

  return (
    <PageFrame title={invoicesVocabulary.title}>
      <p data-testid="invoice-error" role="alert">
        {failure === 'not-found' ? invoicesVocabulary.notFound : invoicesVocabulary.failed}
      </p>
      {failure === 'not-found' ? (
        <Link to="/invoices">{invoicesVocabulary.back}</Link>
      ) : (
        <Button onClick={reload} type="button" variant="outline">
          {vocabulary.access.retry}
        </Button>
      )}
    </PageFrame>
  )
}
```

The list page picks the state:

```tsx
// features/invoices/route/invoices-page.tsx
import type { InvoicePage } from '@tc96/invoices/contract'
import { type Forbidden, isForbidden } from '../../core/api/forbidden'
import { InvoicesList } from '../components/invoices-list'
import { invoicesVocabulary } from '../vocabulary'
import { InvoiceErrorPage } from './invoice-error-page'
import { InvoicesEmptyPage } from './invoices-empty-page'
import type { InvoicesSearch } from './search'

type InvoicesPageProps = { result: InvoicePage | Forbidden; search: InvoicesSearch }

/** The invoices of the active organization (`/invoices`): a 403 is the error page, none is the empty page. */
export function InvoicesPage({ result, search }: InvoicesPageProps) {
  if (isForbidden(result)) return <InvoiceErrorPage failure={result.reason} />
  if (result.total === 0) return <InvoicesEmptyPage />
  return (
    <PageFrame description={invoicesVocabulary.description} title={invoicesVocabulary.title}>
      <InvoicesList limit={search.limit} offset={search.offset} page={result} />
    </PageFrame>
  )
}
```

```tsx
// features/invoices/route/invoices-empty-page.tsx
import { Empty, EmptyContent, EmptyDescription, EmptyHeader, EmptyTitle } from '@tc96/ui/empty'
import { invoicesVocabulary } from '../vocabulary'

/** The screen of an organization with no invoice yet: what the screen is for, and the way to create the first. */
export function InvoicesEmptyPage() {
  return (
    <PageFrame description={invoicesVocabulary.description} title={invoicesVocabulary.title}>
      <Empty data-testid="invoices-empty">
        <EmptyHeader>
          <EmptyTitle>{invoicesVocabulary.empty.title}</EmptyTitle>
          <EmptyDescription>{invoicesVocabulary.empty.description}</EmptyDescription>
        </EmptyHeader>
        <EmptyContent>{/* the create form, when the capability has one */}</EmptyContent>
      </Empty>
    </PageFrame>
  )
}
```

```tsx
// features/invoices/route/invoice-single-page.tsx
import { Link } from '@tanstack/react-router'
import type { Invoice } from '@tc96/invoices/contract'
import { type Forbidden, isForbidden } from '../../core/api/forbidden'
import { invoicesVocabulary } from '../vocabulary'
import { InvoiceErrorPage } from './invoice-error-page'

/** One invoice (`/invoices/:id`); `null` and a 403 are the error page. */
export function InvoiceSinglePage({ result }: { result: Invoice | Forbidden | null }) {
  if (result === null) return <InvoiceErrorPage failure="not-found" />
  if (isForbidden(result)) return <InvoiceErrorPage failure={result.reason} />
  return (
    <PageFrame title={result.title}>
      <div data-testid="invoice">{/* the invoice's fields and its edit control */}</div>
      <Link to="/invoices">{invoicesVocabulary.back}</Link>
    </PageFrame>
  )
}
```

The URL's search, parsed by the route's `validateSearch`; a value the URL leaves out is a default, never a parse error:

```ts
// features/invoices/route/search.ts
import { listInvoicesQuery } from '@tc96/invoices/contract'
import type { z } from 'zod'

export const invoicesSearch = listInvoicesQuery.strip()
export type InvoicesSearch = z.infer<typeof invoicesSearch>

/** The values the URL leaves out: a search equal to them reads as the bare `/invoices`. */
export const invoicesSearchDefaults = { limit: 20, offset: 0 } as const
```

The component a route file mounts reads the router and hands the page plain props, so the page renders in a test without a route:

```tsx
// features/invoices/route/invoices-route-page.tsx
import { getRouteApi } from '@tanstack/react-router'
import { InvoicesPage } from './invoices-page'

const route = getRouteApi('/_authed/invoices/')

export function InvoicesRoutePage() {
  return <InvoicesPage result={route.useLoaderData()} search={route.useSearch()} />
}
```

## `components/` (L, D, A)

The list renders the page it receives; where the page comes from is the route's business:

```tsx
// features/invoices/components/invoices-list.tsx
import { Link } from '@tanstack/react-router'
import type { InvoicePage } from '@tc96/invoices/contract'
import { invoicesVocabulary } from '../vocabulary'

type InvoicesListProps = { page: InvoicePage; limit: number; offset: number }

/** One page of invoices, each linking to its own screen, with the links to the previous and the next page. */
export function InvoicesList({ page, limit, offset }: InvoicesListProps) {
  return (
    <section className="space-y-4">
      <p className="text-muted-foreground text-sm" data-testid="invoices-total">
        {invoicesVocabulary.total(page.total)}
      </p>
      <ul className="space-y-2" data-testid="invoices">
        {page.items.map((invoice) => (
          <li key={invoice.id}>
            <Link params={{ id: String(invoice.id) }} to="/invoices/$id">
              {invoice.title}
            </Link>
          </li>
        ))}
      </ul>
      <nav className="flex gap-3">
        {offset > 0 ? (
          <Link search={{ limit, offset: Math.max(0, offset - limit) }} to="/invoices">
            {invoicesVocabulary.previous}
          </Link>
        ) : null}
        {page.hasMore ? (
          <Link search={{ limit, offset: offset + limit }} to="/invoices">
            {invoicesVocabulary.next}
          </Link>
        ) : null}
      </nav>
    </section>
  )
}
```

A form calls a server function, treats the expected refusal as a value and the unexpected one in `catch`, then posts a notice and reloads the route. The schema lives in `forms/` once it outgrows the component; the validation rules are `react-form`'s. The skeleton:

```tsx
// features/invoices/components/invoice-create-form.tsx (the parts the structure decides)
import { useForm } from '@tanstack/react-form'
import { useRouter } from '@tanstack/react-router'
import { createInvoiceBody } from '@tc96/invoices/contract'
import { useState } from 'react'
import { isForbidden } from '../../core/api/forbidden'
import { createInvoiceFn } from '../server/create-invoice'
import { invoicesVocabulary } from '../vocabulary'

export function InvoiceCreateForm() {
  const router = useRouter()
  const [failure, setFailure] = useState<string>()

  const form = useForm({
    defaultValues: { title: '' },
    validators: { onSubmit: createInvoiceBody },
    onSubmit: async ({ value, formApi }) => {
      setFailure(undefined)
      try {
        const result = await createInvoiceFn({ data: value })
        if (isForbidden(result)) return setFailure(invoicesVocabulary.forbidden)
        formApi.reset()
        // post `invoicesVocabulary.create.done` through the notice the repository's frame offers
        await router.invalidate()
      } catch {
        setFailure(invoicesVocabulary.create.failed)
      }
    },
  })
  // render: <form data-testid="invoice-create-form">, the alert when `failure`, the fields, the submit button
}
```

## `hooks/` — the state of an action (A)

```ts
// features/<c>/hooks/use-<verb>.ts
import { useState } from 'react'
import { doFn } from '../server/<verb>'

export type DoState = 'idle' | 'pending' | 'failed'

/** The pure sequence, testable with doubles; the hook only adds state. */
export async function doAndLeave(url: string, { run = () => doFn(), leave = (to: string) => window.location.assign(to) } = {}) {
  await run()
  leave(url)
}

export function useDo(url: string) {
  const [state, setState] = useState<DoState>('idle')
  const run = async () => {
    setState('pending')
    try {
      await doAndLeave(url)
    } catch {
      setState('failed')
    }
  }
  return { state, run }
}
```

An effect that subscribes to the browser (`pageshow`, `storage`) removes its listener in its cleanup.

## `index.ts` — the door (all)

```ts
// features/invoices/index.ts
export * from './route/invoice-error-page'
export * from './route/invoices-route-page'
export * from './route/search'
export * from './server/get-invoice'
export * from './server/list-invoices'
```

Exactly what a route file or a sibling feature imports, from any layer, and nothing else; `export *` only. When a sibling needs a component, a hook or a wire mapping of the capability, it is added here; the sibling never imports a path inside the feature. When the barrel would close an import cycle, the route files import from `route/invoices-route.ts` (also `export *`) and nothing else does.

## Routes — one folder per route (L, D)

The folder sits under the repository's private layout (`routes/_authed/` in tc96-mono; another parent, such as a workspace segment, when the repository has one). The examples use `_authed/`.

```tsx
// routes/_authed/invoices/index.tsx
import { createFileRoute } from '@tanstack/react-router'
import { InvoiceErrorPage, InvoicesRoutePage, invoicesSearch, listInvoicesFn } from '../../../features/invoices'

export const Route = createFileRoute('/_authed/invoices/')({
  validateSearch: invoicesSearch,
  loaderDeps: ({ search }) => search,
  loader: ({ deps }) => listInvoicesFn({ data: deps }),
  component: InvoicesRoutePage,
  errorComponent: () => <InvoiceErrorPage failure="failed" />,
})
```

```tsx
// routes/_authed/invoices/$id.tsx
import { createFileRoute } from '@tanstack/react-router'
import { getInvoiceFn, InvoiceErrorPage, InvoiceSinglePage } from '../../../features/invoices'

export const Route = createFileRoute('/_authed/invoices/$id')({
  loader: ({ params }) => {
    const id = Number(params.id)
    return Number.isSafeInteger(id) && id > 0 ? getInvoiceFn({ data: { id } }) : null
  },
  component: InvoiceRoute,
  errorComponent: () => <InvoiceErrorPage failure="failed" />,
})

function InvoiceRoute() {
  return <InvoiceSinglePage result={Route.useLoaderData()} />
}
```

When the app declares its routes in `src/routes.ts` (`@tanstack/virtual-file-routes`), each file is added there; the URL may be in the product's language, the folder keeps the capability's name:

```ts
// src/routes.ts, inside the private layout
  route('/faturas', [index('_authed/invoices/index.tsx'), route('/$id', '_authed/invoices/$id.tsx')]),
```

Never `invoices.index.tsx` or `invoices.$id.tsx`; never a sibling `invoices.tsx` layout (a shared layout is `invoices/route.tsx` with `<Outlet />`). Run `bun run build` in the app to regenerate `routeTree.gen.ts`.

## Tests

`apps/admin/test/invoices.test.ts` — the `api/` functions as the server runs them:

```ts
import { afterEach, describe, expect, spyOn, test } from 'bun:test'
import { getInvoice } from '../src/features/invoices/api/get-invoice'
import { listInvoices } from '../src/features/invoices/api/list-invoices'
import { inRequest, visitorRequest } from './start-request'

const cookie = 'better-auth.session_token=abc'
// Bun's `typeof fetch` also carries `preconnect`, which a test double does not need.
const answering = (response: () => Response) =>
  spyOn(globalThis, 'fetch').mockImplementation((async () => response()) as unknown as typeof fetch)
const asVisitor = <T>(run: () => Promise<T>) => inRequest(visitorRequest(cookie), run)

afterEach(() => {
  ;(globalThis.fetch as unknown as { mockRestore?: () => void }).mockRestore?.()
})

const noOrganization = () =>
  Response.json(
    { type: 'about:blank', title: 'Forbidden', status: 403, reason: 'no-organization', detail: 'No active organization' },
    { status: 403 },
  )
const failing = () => Response.json({ type: 'about:blank', title: 'Internal server error', status: 500 }, { status: 500 })

describe('listInvoices', () => {
  test('returns the page', async () => {
    answering(() => Response.json({ items: [], total: 0, hasMore: false }))
    expect(await asVisitor(() => listInvoices({ limit: 20, offset: 0 }))).toMatchObject({ total: 0 })
  })

  test('returns the forbidden state on a 403, with its reason', async () => {
    answering(noOrganization)
    expect(await asVisitor(() => listInvoices({ limit: 20, offset: 0 }))).toEqual({
      forbidden: true,
      reason: 'no-organization',
    })
  })

  test('throws any other error', async () => {
    answering(failing)
    await expect(asVisitor(() => listInvoices({ limit: 20, offset: 0 }))).rejects.toBeDefined()
  })
})

describe('getInvoice', () => {
  test('returns null on a 404', async () => {
    answering(() => Response.json({ type: 'about:blank', title: 'Not Found', status: 404 }, { status: 404 }))
    expect(await asVisitor(() => getInvoice(9))).toBeNull()
  })
})
```

One rule per test: a title with "and" is two tests, so each maps to one scenario.

The app's page test file — add one `describe` per page, reusing its router helper:

```tsx
describe('InvoicesPage', () => {
  test('lists the invoices under the title, each linking to its own screen', () => {
    const html = inRouter(<InvoicesPage result={page([invoice(1, 'Março')])} search={{ limit: 20, offset: 0 }} />)
    expect(html).toContain('>Faturas</h1>')
    expect(html).toContain('href="/invoices/1"')
  })

  test('is the empty page when the organization has none', () => {
    expect(inRouter(<InvoicesPage result={page([])} search={{ limit: 20, offset: 0 }} />)).toContain('data-testid="invoices-empty"')
  })

  test('is the error page on a 403, with the reason', () => {
    expect(inRouter(<InvoicesPage result={forbidden('missing-permission')} search={{ limit: 20, offset: 0 }} />)).toContain(
      '>Sem permissão</h1>',
    )
  })
})
```

## `test-cases/<area>/invoices.md` (or `test-cases/invoices/<topic>.md`)

```markdown
# <Area> · Faturas

Origin: `.specs/features/<ID>/spec.md` (AC-1 … AC-n).

| ID | Scenario | Origin | Type | Level | Priority | Tags | Proof |
| --- | --- | --- | --- | --- | --- | --- | --- |
| INV-LIST-01 | A lista mostra as faturas da organização ativa | <ID> AC-1 | automated | integration | critical | smoke | `apps/admin/test/<page test file>::InvoicesPage > lists the invoices under the title, each linking to its own screen` |
| INV-LIST-02 | Uma organização sem fatura vê a página vazia | <ID> AC-2 | automated | integration | high | regression | `apps/admin/test/<page test file>::InvoicesPage > is the empty page when the organization has none` |
| INV-LIST-03 | Um 403 vira a página "Sem permissão", nunca o error boundary | <ID> AC-n | automated | integration | critical | security | `apps/admin/test/invoices.test.ts::listInvoices > returns the forbidden state on a 403, with its reason` |
| INV-LIST-04 | Uma fatura de outra organização responde "não encontrada" | <ID> AC-n | automated | integration | critical | security | `apps/admin/test/invoices.test.ts::getInvoice > returns null on a 404` |
| INV-LIST-05 | Uma falha do api oferece "Tentar de novo" | <ID> AC-n | automated | integration | normal | regression | |

## Lacunas

- INV-LIST-05: <why there is no proof>. Decide: <who>.
```

The scenario titles follow the repository's language (`test-cases/` is pt-BR in tc96-mono); IDs are stable and never reused.

## `apps/playwright/src/e2e/invoices/invoices.e2e.ts`

```ts
import { type Account, expect, newAccount, test } from '../../fixtures'

let account: Account

test.beforeEach(async ({ page, signUpThroughApi }) => {
  account = newAccount()
  await signUpThroughApi(account, page.request)
})

test.afterEach(async ({ cleanupUser }) => {
  await cleanupUser(account.email)
})

test('a signed-in owner opens the invoices list', { tag: '@invoices' }, async ({ page, env }) => {
  await page.goto(`${env.adminUrl}/invoices`)
  await expect(page.getByRole('heading', { level: 1 })).toHaveText('Faturas')
})
```

A spec is `*.e2e.ts`, never `*.spec.ts`; a unique email per test; data removed through the fixtures, never raw SQL. The journey itself is `playwright-build`'s.
