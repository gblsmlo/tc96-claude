import { expect, test } from 'bun:test'
import { sum } from '../src/format'

test('sums the amounts', () => {
  expect(sum([10, 20, 5.5])).toBe(35.5)
})
