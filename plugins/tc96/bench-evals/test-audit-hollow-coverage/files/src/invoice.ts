export type Member = { id: string; companyId: string }
export type Invoice = { id: string; companyId: string; total: number }

export function readInvoice(member: Member, id: string, invoices: Invoice[]): Invoice | undefined {
  return invoices.find((invoice) => invoice.id === id && invoice.companyId === member.companyId)
}
