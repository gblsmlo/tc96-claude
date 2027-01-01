import { expect, test } from 'bun:test'
import { itemsLabel } from '../src/label'

test.each([
  [0, 'No items'],
  [1, '1 item'],
  [2, '2 items'],
  [10, '10 items'],
])('labels %d items', (count, label) => {
  expect(itemsLabel(count)).toBe(label)
})
