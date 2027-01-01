export type Payment = { id: string; amount: number; refunded: number }

export function refund(payment: Payment, amount: number): Payment {
  const valid = amount > 0 && amount <= payment.amount - payment.refunded
  return valid ? { ...payment, refunded: payment.refunded + amount } : payment
}
