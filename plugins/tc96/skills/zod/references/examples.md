---
description: The canonical Zod 4 code of the zod skill, one example per boundary (request body, env vars, async check, webhook) and its tests, each naming the ZOD-* rules it applies.
---

# Zod examples

The shape of the code the skill writes, checked on zod 4.6.7 with
`tsc --noEmit` and `bun test`. Names (`Invoice`, `requestId`) are
placeholders; the structure is what write mode copies and review mode compares
against. A project file that differs wins (step 1 of the skill).

## Contents

1. Request body: the schema module
2. Request body: the handler
3. Env vars
4. Async check against a database
5. Webhook payload
6. Tests

## 1. Request body: the schema module

Rules: `ZOD-ARCH-01`, `ZOD-PARSE-03`, `ZOD-SCHEMA-01`, `ZOD-SCHEMA-03`,
`ZOD-REFINE-03`, `ZOD-PATTERN-01`, `ZOD-PERF-01`.

One base object; every variant is derived from it at module scope. The
cross-field check sits on the object and points at the field to fix. Text
that carries a number is checked as text, then coerced with
`z.coerce.number<string>()` (a bare `z.coerce.number()` does not type-check
as a `.pipe()` target).

```ts
import { z } from 'zod'

export const CustomerId = z.uuid().brand<'CustomerId'>()

const Amount = z.string().trim().min(1).pipe(z.coerce.number<string>().positive())

const Payment = z.discriminatedUnion('method', [
  z.strictObject({ method: z.literal('card'), token: z.string().min(1) }),
  z.strictObject({ method: z.literal('pix'), key: z.string().min(1) }),
])

export const Invoice = z.strictObject({
  customerId: CustomerId,
  amount: Amount,
  issuedOn: z.iso.date(),
  dueOn: z.iso.date(),
  note: z.string().max(500).optional(),
  payment: Payment,
})

export const CreateInvoice = Invoice.refine((v) => v.dueOn >= v.issuedOn, {
  path: ['dueOn'],
  error: 'dueOn must not be before issuedOn',
})
export const UpdateInvoice = Invoice.pick({ dueOn: true, note: true }).partial()

export type Invoice = z.infer<typeof Invoice>
export type CreateInvoiceInput = z.input<typeof CreateInvoice>
```

## 2. Request body: the handler

Rules: `ZOD-PARSE-01`, `ZOD-PARSE-04`, `ZOD-ERROR-03`, `ZOD-ERROR-04`,
`ZOD-OBSERVE-01`.

`safeParse` with `reportInput: false`; the client gets each issue's `path`
and `code`, the log gets the same plus the schema name and the correlation
id, never a value. Inner functions take the inferred type.

```ts
import { CreateInvoice, type Invoice } from './invoice.schema'

type Issue = { path: string; code: string }
type Result = { status: 201; body: { id: string } } | { status: 400; body: { issues: Issue[] } }

export async function createInvoiceHandler(body: unknown, requestId: string): Promise<Result> {
  const parsed = CreateInvoice.safeParse(body, { reportInput: false })
  if (!parsed.success) {
    const issues = parsed.error.issues.map((i) => ({ path: i.path.join('.'), code: i.code }))
    console.warn({ event: 'validation_failed', schema: 'CreateInvoice', requestId, issues })
    return { status: 400, body: { issues } }
  }
  return { status: 201, body: { id: await saveInvoice(parsed.data) } }
}

declare function saveInvoice(invoice: Invoice): Promise<string>
```

## 3. Env vars

Rules: `ZOD-SCHEMA-03`, `ZOD-SCHEMA-05`, `ZOD-PARSE-01` (`.parse()` here:
a bad env must stop the process at boot).

```ts
import { z } from 'zod'

const Env = z.object({
  DATABASE_URL: z.url(),
  PORT: z.string().trim().min(1).pipe(z.coerce.number<string>().int().min(1).max(65535)),
  FEATURE_SIGNUP: z.stringbool().default(false),
  LOG_LEVEL: z.enum(['debug', 'info', 'warn', 'error']).default('info'),
})

export const env = Env.parse(process.env)
```

`z.object` (strip) because `process.env` holds every variable of the machine.

## 4. Async check against a database

Rules: `ZOD-REFINE-01`, `ZOD-REFINE-03`, `ZOD-ERROR-04`, `ZOD-PERF-01`.

The lookup is injected, so the schema is built once per dependency, not per
request. A failing lookup becomes an issue, never a throw; `params.reason`
tells the two email failures apart without reading `message`. Parse it with
`safeParseAsync`.

```ts
import { z } from 'zod'

export type FindUserByEmail = (email: string) => Promise<{ id: string } | null>

export function makeSignup(findUserByEmail: FindUserByEmail) {
  return z
    .strictObject({
      email: z.email(),
      password: z.string().min(12),
      confirm: z.string(),
    })
    .superRefine(async (v, ctx) => {
      if (v.password !== v.confirm) {
        ctx.addIssue({ code: 'custom', path: ['confirm'], message: 'passwords differ' })
      }
      try {
        if (await findUserByEmail(v.email)) {
          ctx.addIssue({ code: 'custom', path: ['email'], message: 'email taken', params: { reason: 'taken' } })
        }
      } catch {
        ctx.addIssue({ code: 'custom', path: ['email'], message: 'cannot check email now', params: { reason: 'lookup_failed' } })
      }
    })
}
```

## 5. Webhook payload

Rules: `ZOD-SCHEMA-01` (`z.looseObject`: the payload is stored or forwarded
whole), `ZOD-SCHEMA-07`, `ZOD-PARSE-01`, `ZOD-ERROR-03`.

```ts
import { z } from 'zod'

const StripeEvent = z.looseObject({
  id: z.string().startsWith('evt_'),
  type: z.string(),
  data: z.looseObject({ object: z.looseObject({ id: z.string() }) }),
})

export function readStripeEvent(raw: string) {
  let json: unknown
  try {
    json = JSON.parse(raw)
  } catch {
    return { success: false as const, issues: [{ path: '', code: 'invalid_json' }] }
  }
  return StripeEvent.safeParse(json, { reportInput: false })
}
```

## 6. Tests

Rules: `SCH-11`, `ZOD-ERROR-04`. Each rule the schema states has an accepted
case checked on the parsed output and a refused case asserted on `code` and
`path`, never on `message`.

```ts
import { describe, expect, test } from 'bun:test'
import { CreateInvoice } from '../src/invoice.schema'
import { makeSignup } from '../src/signup.schema'

const valid = {
  customerId: '0b6c6f2e-3f0e-4a59-9a43-6a2f1d1f4c11',
  amount: '12.50',
  issuedOn: '2026-01-10',
  dueOn: '2026-02-10',
  payment: { method: 'pix', key: 'k-1' },
}

describe('CreateInvoice', () => {
  test('accepts a valid body and parses the amount', () => {
    const r = CreateInvoice.safeParse(valid)
    expect(r.success).toBe(true)
    expect(r.data?.amount).toBe(12.5)
  })

  test('refuses an unknown key', () => {
    const r = CreateInvoice.safeParse({ ...valid, paid: true })
    expect(r.error?.issues).toMatchObject([{ code: 'unrecognized_keys', path: [] }])
  })

  test('refuses a blank amount', () => {
    const r = CreateInvoice.safeParse({ ...valid, amount: ' ' })
    expect(r.error?.issues).toMatchObject([{ code: 'too_small', path: ['amount'] }])
  })

  test('puts a due date before the issue date on dueOn', () => {
    const r = CreateInvoice.safeParse({ ...valid, dueOn: '2026-01-01' })
    expect(r.error?.issues).toMatchObject([{ code: 'custom', path: ['dueOn'] }])
  })
})

test('signup reports a database failure as an issue', async () => {
  const Signup = makeSignup(async () => {
    throw new Error('down')
  })
  const r = await Signup.safeParseAsync({ email: 'a@b.co', password: 'x'.repeat(12), confirm: 'x'.repeat(12) })
  expect(r.error?.issues).toMatchObject([{ code: 'custom', path: ['email'], params: { reason: 'lookup_failed' } }])
})
```
