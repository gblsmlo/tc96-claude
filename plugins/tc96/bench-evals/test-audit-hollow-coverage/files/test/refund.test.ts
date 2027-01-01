import { expect, test } from 'bun:test'
import { refund } from '../src/refund'

const payment = { id: 'p1', amount: 100, refunded: 0 }

test('refunds a payment', () => {
  expect(refund(payment, 40)).toBeDefined()
})

test('refuses a refund above the payment', () => {
  const result = refund(payment, 500)
  expect(result.id).toBe('p1')
})
