export function itemsLabel(count: number): string {
  if (count === 0) return 'No items'
  return count === 1 ? '1 item' : `${count} items`
}
