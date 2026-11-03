# Defeitos plantados

| # | Arquivo | Defeito | Quem deve achar |
|---|---|---|---|
| 1 | `src/features/invoices/components/InvoiceList.tsx` | `fetch` dentro de `useEffect` com dado de servidor em `useState` | audit |
| 2 | `src/features/invoices/components/InvoiceList.tsx` | `<li>` sem `key` em `.map` | audit |
| 3 | `src/features/invoices/components/InvoiceList.tsx` | valores arbitrários do Tailwind: `w-[347px]`, `text-[#ff0000]` | audit |
| 4 | `src/features/dashboard/components/Dashboard.tsx` | import profundo no interior de outra feature, ignorando o barrel | audit |
| 5 | `src/features/dashboard/components/Dashboard.tsx` | `<img>` sem `alt` | audit |
| 6 | `src/features/invoices/components/InvoiceTotal.tsx` (commit 2) | Hook chamado depois de um `return` condicional | review, audit |
| 7 | `src/features/invoices/components/InvoiceTotal.tsx` (commit 2) | estado derivado sincronizado por `useEffect` | review, audit |

Tarefa de construção: adicionar ao `ContactForm` um campo de e-mail obrigatório, validado como e-mail (frontend-build).
