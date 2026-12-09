# Errors: one contract, one platform feature, one page per kind of failure

How a failure travels from the api to the screen, the same way in every capability. Decided on 2026-12-09 and built first in lemind (`@lemind/errors`, `apps/admin/src/features/error`, `src/layouts/error-layout.tsx`). There are no special pages and no error page per feature: the router's default error and not-found components are the only pages of a failure, they render in a template without the app's navigation, and a capability only declares its words in the route's `staticData`.

## Three parts, three places

| Part | What it is | Where it lives | Who reads it |
| --- | --- | --- | --- |
| The code | What happened, for a machine: a kind (`forbidden`, `not-found`, `conflict`, `invalid`), the reason of a 403, the fields of an invalid body | `@<scope>/errors/contract`, an isomorphic package (Zod only) | the api writes it, the client reads it |
| The translation | An api answer turned into a value, and a value turned into a thrown failure | `features/error/lib/` (`toAppError`, `settle`, `unwrap`, `throwAppError`, `requirePermission`) | every `<c>.server.ts`, every loader and guard |
| The presentation | The pages, their template, the generic words | `features/error/pages/`, `src/layouts/error-layout.tsx`, registered once on the router | the router, for every route |

No Portuguese in the contract, no status code in a component, no capability in `features/error`: it imports only the platform features (`core`, and `auth` for the sign-out of an account refusal).

## The use cases and their one treatment

| Case | Raised by | Shown by |
| --- | --- | --- |
| No session (401) | the private layout's guard | a redirect to the sign-in (lemind: on the web); not a page of the admin |
| First access, no workspace yet | the workspace guard | a redirect to the onboarding: a flow, not a failure |
| The session could not be read | the private layout's `beforeLoad` throws | `AppErrorPage`, "Tentar de novo" |
| No active workspace, an archived member | the workspace guard: `throwAppError({ kind: 'forbidden', reason })` | `AppErrorPage`, no permission, "Verificar de novo", "Sair", "Ir para o início" |
| A role without the permission of an area | the area's `beforeLoad`: `requirePermission(can…(context.role))` | `AppErrorPage`, no permission with the area's words |
| The api refuses a read (403) | the loader: `unwrap(outcome)` | `AppErrorPage`, no permission with the api's reason |
| A record that does not exist (404), a slug of another workspace, an unknown URL | `unwrap` → `notFound()`, the slug guard, the router | `AppNotFoundPage`: the record's noun and its list's way back, or "Página não encontrada" |
| An unexpected failure (5xx, network, a render bug) | thrown as it is | `AppErrorPage`, "Tentar de novo" |
| One block of a working page fails | its component | inline, in the block: the page around it works |
| A write is refused (403, 404, 409, 422) | the mutation returns the `Outcome` | an alert beside the control: no boundary sees an event handler |

A URL rename stays a redirect: it is not a failure.

## The contract

```ts
// packages/core/errors/src/contract.ts  →  @<scope>/errors/contract
import { z } from 'zod'

export const forbiddenReason = z.enum(['no-workspace', 'archived-member', 'missing-permission'])

// RFC 9457 Problem Details, with `reason` as an extension member on a 403 (RFC 9457 § 3.2).
export const problemSchema = z.object({
  type: z.string(),
  title: z.string(),
  status: z.number().int(),
  detail: z.string().optional(),
  reason: forbiddenReason.optional(),
  errors: z.array(z.object({ path: z.string(), message: z.string() })).optional(),
})

export const errorKind = z.enum(['forbidden', 'not-found', 'conflict', 'invalid'])

/** The expected failure a client keeps as a value; `unknown` is a 403 whose body names no reason this contract knows. */
export const appError = z.object({
  kind: errorKind,
  reason: z.enum([...forbiddenReason.options, 'unknown']).optional(),
  fields: problemSchema.shape.errors,
})

export type ForbiddenReason = z.infer<typeof forbiddenReason>
export type Problem = z.infer<typeof problemSchema>
export type ErrorKind = z.infer<typeof errorKind>
export type AppError = z.infer<typeof appError>
export type AccessReason = NonNullable<AppError['reason']>
```

- The reasons are the repository's: name the ways its access layer refuses (lemind: no workspace on the session, an archived member, a role without the permission).
- The api imports `problemSchema` from here instead of declaring its own, and every 403 carries `reason`. An api that sends no `reason` leaves every 403 on the `unknown` text: fix the api, never the reader.
- A refusal that belongs to one capability (`owner-only`, `cannot-share`) is a code of that capability's contract, not a reason here; the write side of it (a `code` member and the notice beside the control) is the next step of this design and is not built yet.

## The api

```ts
// apps/api/src/utils/problem/index.ts
import { type Problem, problemSchema } from '@<scope>/errors/contract'
export { type Problem, problemSchema }

export const problem = (
  status: number,
  title: string,
  { type = 'about:blank', ...extra }: Partial<Pick<Problem, 'type' | 'detail' | 'reason' | 'errors'>> = {},
): Problem => ({ type, title, status, ...extra })

// apps/api/src/utils/access/index.ts — the access layer names the reason
const noWorkspace = {
  first_access: { detail: 'Create a workspace first', reason: 'no-workspace' },
  archived: { detail: 'Your membership in this workspace is archived', reason: 'archived-member' },
  unresolved: { detail: 'No active workspace on this session', reason: 'no-workspace' },
} as const
// …
return status(403, problem(403, 'No active workspace', noWorkspace[access.kind]))
```

## The platform feature `features/error/`

```
features/error/
├── lib/
│   ├── to-app-error.ts        toAppError({ status, value }): AppError | null — 403, 404, 409, 422; anything else null
│   ├── outcome.ts             Outcome<T>, succeeded, failureOf, settle (one Eden answer), mapOutcome
│   ├── app-error-exception.ts throwAppError(error): never · readAppError(caught): AppError | null
│   ├── unwrap.ts              unwrap(outcome): the value · notFound() on not-found · throwAppError on any other refusal
│   ├── require-permission.ts  requirePermission(allowed, reason = 'missing-permission') for a beforeLoad
│   └── frameless-shell.tsx    FramelessShell (the layout that draws the app's navigation) · useFramelessShell()
├── config/
│   ├── vocabulary.ts          the generic words: each reason, "Verificar de novo", "Tentar de novo", "Ir para o início", "Página não encontrada"
│   └── router-options.ts      { defaultErrorComponent: AppErrorPage, defaultNotFoundComponent: AppNotFoundPage, notFoundMode: 'root' }
├── components/
│   └── no-permission.tsx      the state surface of kind `permission`: the statement, why, the way to a new session, its actions
├── pages/
│   ├── app-error-page.tsx     ({ error, reset }): forbidden → NoPermission with the failing route's staticData.access · else the failure with its retry
│   └── app-not-found-page.tsx the failing route's staticData.record (noun and list) or the generic words
└── index.ts                   export * of the above
```

```ts
// src/router.tsx
const router = createRouter({ routeTree, context: { queryClient }, ...errorRouterOptions })

declare module '@tanstack/react-router' {
  interface StaticDataRouteOption {
    access?: { subject: string; statement: string }
    record?: { singular: string; article: 'o' | 'a'; list: { label: string; to: string } }
  }
}
```

The facts this rests on (TanStack Router 1.170, read in `node_modules`):

- A route without its own `errorComponent` takes the router's `defaultErrorComponent` (`Match.js`); one without `notFoundComponent` takes `defaultNotFoundComponent` (`renderRouteNotFound.js`). So no route declares either.
- An `Error` crosses SSR with only its `message` (`router-core/.../ShallowErrorPlugin.js`): `throwAppError` writes the `AppError` into the message and `readAppError` parses it back with the contract. Never `instanceof` a custom class, never a custom field.
- A thrown Eden error does not survive either: Eden throws `EdenFetchError`, an `Error` subclass, and a server function serializes what its handler throws with the same plugin (`@tanstack/start-server-core/dist/esm/server-functions-handler.js`), so it reaches the browser as `Error("[object Object]")` without `status`. A `.server.ts` therefore never throws an expected refusal: it returns it as an `Outcome` (`settle`). `readAppError` also reads a raw `{ status, value }` (through `toAppError`), but that only helps where the value never crossed a serializer.
- The error component renders inside the failing match's context: `useMatch({ strict: false })` there returns its `staticData`. A `notFound()` from a loader bubbles to the root, where `useMatch` returns the root: `AppNotFoundPage` reads the first match of the router state whose status is not `success`.
- `notFoundMode: 'root'`: with the default `fuzzy`, an unknown URL under a layout stops inside that layout's frame.
- The retry is `router.invalidate()` (TanStack's advice for a load error), with every query marked stale first: lemind overrides `router.invalidate` in `getRouter` to `invalidateQueries()` before it, so no page needs a query key.

### No navigation on an error page

`src/layouts/error-layout.tsx` is the template: the whole screen, centered, no navigation. On the server TanStack renders the failing route's error component in place of that route, inside its parents (`Match.js`), so the template alone would sit inside the app's frame. The layout route that draws the navigation renders through `FramelessShell`, which drops the frame when a match below it has status `error` or `notFound` (the router state, so it also holds on the server) or when an error page reports itself (`useFramelessShell`, for a render error caught in the browser, whose match stays `success`). A test fails if either signal is removed.

```tsx
// routes/_authed/_app/$slug.tsx
function WorkspaceLayout() {
  return <FramelessShell frame={(outlet) => <AppShell …>{outlet}</AppShell>} />
}
```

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
