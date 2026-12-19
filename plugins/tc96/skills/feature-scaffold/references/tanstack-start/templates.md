---
description: Index of the templates of a TanStack Start client feature, with the placeholders to replace and the shape each section serves.
docs:
  - https://tanstack.com/start/latest/docs/framework/react/guide/server-functions
---

# Templates

Written from `features/tasks/` of tc96-mono, renamed to a capability `invoices` / `invoice`. Replace `@tc96/` with the repository's scope, `CollectionLayout` and `SingleLayout` with the layouts of the repository's `src/layouts/` (the templates its other pages render in), `invoices` / `invoice` / `Invoices` / `Invoice` with the capability, and the vocabulary's words with the product's. The domain package (`@tc96/invoices/contract`) and the api routes (`/invoices`) must already exist: the client imports their schemas and types, it never writes its own.

Each section names the shape that needs it: **L** list and detail, **D** detail and edit, **A** action only, **G** guard or session. The flow these files make is in [layers.md](layers.md#the-data-flow-by-example).

| File | Holds | Shapes |
| --- | --- | --- |
| [templates-data.md](templates-data.md) | `functions/` (the `.server.ts` / `.functions.ts` pair, the `.client.ts`), `lib/` | L, D, A, G |
| [templates-routes.md](templates-routes.md) | `src/router.tsx`, route pages and search, the guard, one folder per route, `index.ts` | L, D, G (A, all for the door) |
| [templates-views.md](templates-views.md) | `pages/`, `components/`, `hooks/` | L, D, A |
| [templates-vocabulary.md](templates-vocabulary.md) | `vocabulary.ts` | L, D, A, G |
| [templates-tests.md](templates-tests.md) | the tests of each layer | all |
| [templates-cases.md](templates-cases.md) | `test-cases/<area>/<c>.md` and the Playwright folder | all |
