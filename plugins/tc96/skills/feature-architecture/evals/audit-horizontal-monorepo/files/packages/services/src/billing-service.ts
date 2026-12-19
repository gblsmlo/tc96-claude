export function invoiceTotal(lines: { cents: number; qty: number }[]) {
  if (lines.length === 0) throw new Error('an invoice needs at least one line')
  return lines.reduce((sum, l) => sum + l.cents * l.qty, 0)
}
