---
description: The test-cases file of a feature and its Playwright journey folder, as templates.
---

# Templates: cases and journeys

Placeholders and shapes are in [templates.md](templates.md).

## `test-cases/<area>/invoices.md` (or `test-cases/invoices/<topic>.md`)

```markdown
# <Area> · Faturas

Origin: `.specs/features/<ID>/spec.md` (AC-1 … AC-n).

| ID | Scenario | Origin | Type | Level | Priority | Tags | Proof |
| --- | --- | --- | --- | --- | --- | --- | --- |
| INV-LIST-01 | A lista mostra as faturas da organização ativa | <ID> AC-1 | automated | integration | critical | smoke | `apps/admin/test/<page test file>::InvoicesPage > lists the invoices under the title, each linking to its own screen` |
| INV-LIST-02 | Uma organização sem fatura vê a página vazia | <ID> AC-2 | automated | integration | high | regression | `apps/admin/test/<page test file>::InvoicesPage > is the empty page when the organization has none` |
| INV-LIST-03 | Um 403 vira a página "Sem permissão" da aplicação, sem o menu lateral | <ID> AC-n | automated | integration | critical | security | `apps/admin/test/invoices.test.ts::listInvoices > keeps a 403 as the refusal, with its reason` |
| INV-LIST-04 | Uma fatura de outra organização responde "não encontrada" | <ID> AC-n | automated | integration | critical | security | `apps/admin/test/invoices.test.ts::getInvoice > keeps a 404 as the refusal` |
| INV-LIST-05 | Uma falha do api oferece "Tentar de novo" | <ID> AC-n | automated | integration | normal | regression | |

## Lacunas

- INV-LIST-05: <why there is no proof>. Decide: <who>.
```

The scenario titles follow the repository's language (`test-cases/` is pt-BR in tc96-mono); IDs are stable and never reused.

## `apps/playwright/src/invoices/`

The capability's specs sit in `apps/playwright/src/<c>/`, beside one fixtures file, with the config's `testDir: 'src'` (the older `src/e2e/<c>/` still runs). One spec per journey; each test gets its own account and organization, so no test sees another's data.

```ts
// apps/playwright/src/invoices/invoices-fixtures.ts
import { type Account, test as base, expect, newAccount } from '../fixtures'

type InvoicesFixtures = {
  /** A new account signed in on the page's context, owner of a new organization; removed after the test. */
  owner: Account
  /** A new account signed in on the page's context, member of no organization: the routes answer it 403. */
  outsider: Account
  /** Creates an invoice in the owner's organization through the api, as the owner. */
  createInvoice: (title: string) => Promise<{ id: number; title: string }>
}

export const test = base.extend<InvoicesFixtures>({
  owner: async ({ page, signUpThroughApi, createOrganization, cleanupUser }, use) => {
    const account = newAccount()
    await signUpThroughApi(account, page.request)
    await createOrganization(page.request)
    await use(account)
    await cleanupUser(account.email)
  },
  outsider: async ({ page, signUpThroughApi, cleanupUser }, use) => {
    const account = newAccount()
    await signUpThroughApi(account, page.request)
    await use(account)
    await cleanupUser(account.email)
  },
  createInvoice: async ({ page, env, owner: _owner }, use) => {
    await use(async (title) => {
      const created = await page.request.post(`${env.apiUrl}/invoices`, { data: { title } })
      expect(created.status(), await created.text()).toBe(201)
      return created.json()
    })
  },
})

export { expect }
```

```ts
// apps/playwright/src/invoices/create-invoice.e2e.ts
import { reactHydrated } from '../fixtures'
import { expect, test } from './invoices-fixtures'

test.use({ storageState: { cookies: [], origins: [] } })

test('submitting the form creates the invoice, which the list shows from the api', { tag: '@invoices' }, async ({ page, env, owner: _owner }) => {
  await page.goto(`${env.adminUrl}/invoices`)
  const submit = page.getByRole('button', { name: 'Criar fatura' })
  await reactHydrated(submit)
  await page.getByLabel('Nova fatura').fill('Fatura E2E')
  await submit.click()

  await expect(page.getByRole('status')).toContainText('Fatura criada.')
  await page.reload()
  await expect(page.getByTestId('invoices').getByRole('link', { name: 'Fatura E2E' })).toBeVisible()
})
```

What only the browser proves, one spec each: the form's submit, the box or button that saves, the link to one item (the route pages read the router and the cache), the 403 page delivered through the cache, and the error page's check-again after the cause is fixed. A spec is `*.e2e.ts`, never `*.spec.ts`; data through the api and removed through the fixtures, never raw SQL. Before calling a proof done, break the rule it proves (drop the invalidation, the `refetchType: 'none'`) and see it fail. The journey itself is `playwright-build`'s.
