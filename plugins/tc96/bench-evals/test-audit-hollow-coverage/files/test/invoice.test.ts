import { expect, test } from 'bun:test'
import { readInvoice } from '../src/invoice'

const invoices = [{ id: 'i1', companyId: 'c1', total: 30 }]

test('reads an invoice of the company', () => {
  expect(readInvoice({ id: 'm1', companyId: 'c1' }, 'i1', invoices)?.total).toBe(30)
})
