---
description: "Templates of the view layer of a TanStack Start feature: one page per state inside a layout, components, and the hooks of an action."
---

# Templates: views

What the screen draws. Placeholders and shapes are in [templates.md](templates.md).

## `pages/` — one page per state, inside a layout (L, D, G)

Each page wraps a layout of `src/layouts/`, the template a kind of page shares: `CollectionLayout` for the list and its states, `SingleLayout` for one record. The layout draws the frame (the title, the notice region, the main area) and knows no capability; the page passes it the title and the words from the vocabulary (Feature Architecture, ARCH-APP-08, ARCH-APP-09).

A feature has no error page: a refusal, a missing record and a failure are thrown by the loader or the guard and shown by the router's pages of `features/error`, in the error template, without the app's navigation ([errors.md](errors.md)). The pages of a state only see a value that loaded.

The list page picks the state from its props; it never reads the router or the cache:

```tsx
// features/invoices/pages/invoices-page.tsx
import type { InvoicePage } from '@tc96/invoices/contract'
import { InvoicesList } from '../components/invoices-list'
import { invoicesVocabulary } from '../vocabulary'
import { InvoicesEmptyPage } from './invoices-empty-page'
import type { InvoicesSearch } from './search'
import { CollectionLayout } from '../../../layouts/collection-layout'

type InvoicesPageProps = { page: InvoicePage; search: InvoicesSearch }

/** The invoices of the active organization (`/invoices`): none is the empty page. */
export function InvoicesPage({ page, search }: InvoicesPageProps) {
  if (page.total === 0) return <InvoicesEmptyPage />
  return (
    <CollectionLayout description={invoicesVocabulary.description} title={invoicesVocabulary.title}>
      <InvoicesList limit={search.limit} offset={search.offset} page={page} />
    </CollectionLayout>
  )
}
```

```tsx
// features/invoices/pages/invoices-empty-page.tsx
import { Empty, EmptyContent, EmptyDescription, EmptyHeader, EmptyTitle } from '@tc96/ui/empty'
import { invoicesVocabulary } from '../vocabulary'
import { CollectionLayout } from '../../../layouts/collection-layout'

/** The screen of an organization with no invoice yet: what the screen is for, and the way to create the first. */
export function InvoicesEmptyPage() {
  return (
    <CollectionLayout description={invoicesVocabulary.description} title={invoicesVocabulary.title}>
      <Empty data-testid="invoices-empty">
        <EmptyHeader>
          <EmptyTitle>{invoicesVocabulary.empty.title}</EmptyTitle>
          <EmptyDescription>{invoicesVocabulary.empty.description}</EmptyDescription>
        </EmptyHeader>
        <EmptyContent>{/* the create form, when the capability has one */}</EmptyContent>
      </Empty>
    </CollectionLayout>
  )
}
```

```tsx
// features/invoices/pages/invoice-single-page.tsx
import { Link } from '@tanstack/react-router'
import type { Invoice } from '@tc96/invoices/contract'
import { SingleLayout } from '../../../layouts/single-layout'
import { invoicesVocabulary } from '../vocabulary'

/** One invoice (`/invoices/:id`). */
export function InvoiceSinglePage({ invoice }: { invoice: Invoice }) {
  return (
    <SingleLayout title={invoice.title}>
      <div data-testid="invoice">{/* the invoice's fields and its edit control */}</div>
      <Link to="/invoices">{invoicesVocabulary.back}</Link>
    </SingleLayout>
  )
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

A control that writes calls `useMutation` with the feature's mutation options; what it invalidates is decided there. The handler treats the refusal as a value and the unexpected failure in `catch`. The schema lives in `forms/` once it outgrows the component; how the form validates and parses is `tanstack-form`'s (`../../../tanstack-form/references/rules/val-parse-on-submit.md`: `onSubmit` receives the input, so parse it first). The skeleton:

```tsx
// features/invoices/components/invoice-create-form.tsx (the parts the structure decides)
import { useForm } from '@tanstack/react-form'
import { useMutation } from '@tanstack/react-query'
import { createInvoiceBody } from '@tc96/invoices/contract'
import { useState } from 'react'
import { invoicesMutations } from '../lib/invoices-mutations'
import { invoicesVocabulary } from '../vocabulary'

export function InvoiceCreateForm() {
  const [failure, setFailure] = useState<string>()
  const create = useMutation(invoicesMutations.create)

  const form = useForm({
    defaultValues: { title: '' },
    validators: { onSubmit: createInvoiceBody },
    onSubmit: async ({ value, formApi }) => {
      setFailure(undefined)
      try {
        const body = createInvoiceBody.parse(value)
        const result = await create.mutateAsync(body)
        if (!result.ok) return setFailure(invoicesVocabulary.create.refused)
        formApi.reset()
        // post `invoicesVocabulary.create.done` through the notice the repository's frame offers
      } catch {
        setFailure(invoicesVocabulary.create.failed)
      }
    },
  })
  // render: <form data-testid="invoice-create-form">, the alert when `failure`, the fields, the submit button
}
```


## `hooks/` — an action whose state outlives one component (A)

Only under the rule of [layers.md](layers.md#hooks). The pure sequence stays testable with doubles; the hook only adds state:

```ts
// features/<c>/hooks/use-<verb>.ts
import { useServerFn } from '@tanstack/react-start'
import { useState } from 'react'
import { doFn } from '../functions/<c>.functions'

export type DoState = 'idle' | 'pending' | 'failed'

export async function doAndLeave(url: string, { run = () => doFn(), leave = (to: string) => window.location.assign(to) } = {}) {
  await run()
  leave(url)
}

export function useDo(url: string) {
  const run = useServerFn(doFn)
  const [state, setState] = useState<DoState>('idle')
  const start = async () => {
    setState('pending')
    try {
      await doAndLeave(url, { run: () => run() })
    } catch {
      setState('failed')
    }
  }
  return { state, run: start }
}
```

An effect that subscribes to the browser (`pageshow`, `storage`) removes its listener in its cleanup.
