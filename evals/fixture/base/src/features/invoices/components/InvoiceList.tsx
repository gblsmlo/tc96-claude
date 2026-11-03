import { useEffect, useState } from 'react'

type Invoice = { id: string; customer: string; total: number }

export function InvoiceList() {
  const [invoices, setInvoices] = useState<Invoice[]>([])
  useEffect(() => {
    fetch('/api/invoices').then((r) => r.json()).then(setInvoices)
  }, [])
  return (
    <ul className="w-[347px] text-[#ff0000]">
      {invoices.map((inv) => (
        <li>{inv.customer} — {inv.total}</li>
      ))}
    </ul>
  )
}
