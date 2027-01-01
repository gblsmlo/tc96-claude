import { afterAll, expect, test } from 'bun:test'
import { isPaid, paymentCallback } from '../src/callback'

const server = Bun.serve({ port: 0, fetch: paymentCallback })
afterAll(() => server.stop(true))

const call = (signature: string, id: string) =>
  fetch(server.url, { method: 'POST', headers: { 'x-signature': signature }, body: JSON.stringify({ id }) })

test('marks the payment as paid', async () => {
  expect((await call('local', 'p1')).status).toBe(204)
  expect(isPaid('p1')).toBe(true)
})

test('refuses a call with another signature', async () => {
  expect((await call('other', 'p2')).status).toBe(401)
  expect(isPaid('p2')).toBe(false)
})
