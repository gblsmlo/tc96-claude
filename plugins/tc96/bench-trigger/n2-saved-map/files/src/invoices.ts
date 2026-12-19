export type InvoiceLine = { description: string; amount: number; quantity: number };

export type Invoice = {
  customerId: string;
  currency: "BRL" | "USD";
  lines: InvoiceLine[];
  payment: { method: "pix"; key: string } | { method: "card"; last4: string; brand: string };
};

const saved: Array<Invoice & { total: number }> = [];

// Handler body of POST /invoices.
export function createInvoice(body: any) {
  const total = body.lines.reduce((sum: number, l: any) => sum + l.amount * 1, 0);
  const invoice = { ...body, total };
  saved.push(invoice);
  return { ok: true as const, invoice };
}
