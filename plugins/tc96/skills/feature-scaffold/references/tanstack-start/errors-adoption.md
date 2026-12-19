---
description: "How a capability plugs into the error standard: the files it adds, its tests, and moving a feature that predates the standard."
---

# Plugging a capability into the error standard

The contract, the platform feature and the pages are in [errors.md](errors.md).

## How a capability plugs in

```ts
// features/invoices/functions/invoices.server.ts — the read keeps the refusal as a value, cached like any answer
export async function getInvoice(id: number) {
  return settle(await createApiClient().invoices({ id }).get())
}
// several calls make one answer: if (a.error) return failureOf(a.error); … return succeeded({ … })
```

```ts
// features/invoices/config/route-data.ts — the words the error pages read, from the private vocabulary
export const invoicesRouteData = { access: invoicesVocabulary.forbidden, record: invoicesVocabulary.invoice.entity }
```

```tsx
// routes/…/invoices/index.tsx — the loader throws the refusal; no errorComponent
export const Route = createFileRoute('/_authed/_app/$slug/invoices/')({
  staticData: { layout: 'collection', title: vocabulary.navigation.invoices, access: invoicesRouteData.access },
  loader: async ({ context: { queryClient }, deps }) => {
    unwrap(await queryClient.query(invoicesQueries.list(deps)))
  },
  component: InvoicesRoutePage,
})

// routes/…/invoices/$id.tsx — a record route also names its record, for the not-found page
staticData: { title: 'Fatura', ...invoicesRouteData },
loader: async ({ context: { queryClient }, params }) => {
  const id = parseInvoiceId(params.id)
  if (id === null) throw notFound()
  unwrap(await queryClient.query(invoicesQueries.detail(id)))
},
```

```tsx
// features/invoices/route/invoices-route-page.tsx — the page of a state gets the plain value
const { data: page } = useSuspenseQuery({ ...invoicesQueries.list(search), select: unwrap })
return <InvoicesPage page={page} search={search} />
```

```tsx
// an area by role: routes/…/invoices/route.tsx (or the one route), before any loader runs
beforeLoad: ({ context }) => requirePermission(canManageInvoices(context.role)),
```

The guard only spares a call the api would refuse: the api still checks every request (TanStack: a route guard is not a data authorization boundary). A permission that depends on the record (`canEditLawsuit(actor, lawsuit)`) has no guard: the api's 403 reaches the page through `unwrap`.

A write keeps the `Outcome`: `onSuccess` invalidates only when `result.ok`, and the control turns `!result.ok` into its alert.

## Tests

| What | Proof | Where |
| --- | --- | --- |
| the contract | a 403 body with a known reason parses; an unknown reason is refused; `appError` keeps `unknown` | `packages/core/errors/test/contract.test.ts` |
| the api | a 403 of the access layer carries its `reason` | the api's test of the route that refuses |
| the translation | each status of `toAppError`; `unwrap` returns, throws `notFound()`, throws the refusal; `readAppError` survives `new Error(message)` alone; `requirePermission` | `apps/admin/test/error-lib.test.ts` |
| the pages | inside a real router: a refusal from a `beforeLoad` shows the route's `access` words and no navigation; a 5xx from a loader shows "Tentar de novo"; a record route's `notFound()` shows its list's way back; a wrong slug and an unknown URL the generic words; a render error drops the frame | `apps/admin/test/error-app-pages.test.tsx`, `error-routes.test.ts` |
| a capability | its `.server.ts` keeps a 403 (with its reason) and a 404 as values and throws a 500; its loader throws them through `unwrap`; its pages of a state render plain values | the capability's own test files |

## Moving a feature to the standard

1. Its `.server.ts` reads return `settle(…)`, or `failureOf` + `succeeded`; `forbiddenFrom` and `null` on 404 go.
2. Its loaders `unwrap` each read (a read not moved yet that answers `null` for a missing record: the loader awaits it and throws `notFound()`; a guard by role goes in `beforeLoad`); its route pages read with `select: unwrap`; its pages of a state take plain values and lose their error branch.
3. It gains `config/route-data.ts` (`access`, and `record` for a record route) from its vocabulary's `forbidden` and entity words; each route spreads it into `staticData`.
4. Its error pages and every `errorComponent` / `notFoundComponent` of its routes are deleted. A route that still needs one is a decision for the owner, never kept silently.
5. Its tests: assertions on the old shape move to the `Outcome`; the tests of its error pages are deleted (the platform's tests prove the pages); the props of the page tests are plain values.
6. Run the capability's scoped tests and compare the failing names with the baseline, then the app's build once.

A read that still swallows a 403 into `null` or `[]`, or throws the Eden error, shows a refusal as "não encontrado" or as the generic failure: the probe's F23 lists it, and it moves to `settle` in its own change.

The probe's F22 checks the platform feature, F23 the older 403 shape, F24 an error page or an `errorComponent` left in a feature or its routes.
