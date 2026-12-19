---
tags: [zod, zod-bench]
max_turns: 40
timeout_seconds: 900
allowed_tools: [Read, Glob, Grep, Skill, Write, Edit, Bash]
---

`createInvoice` in `src/invoices.ts` is the handler body of `POST /invoices` and trusts whatever JSON arrives. Problems:

- The mobile app sends `amount` as a decimal string (`"12.50"`), and the invoice total comes out as garbage. Totals must be `sum(amount × quantity)`.
- Someone posted `"paid": true` in the body and it was saved on the invoice.
- A `pix` payment arrived with card fields and no `key`.

Write a Zod schema for the body (amounts may arrive as decimal strings or numbers), use it in `createInvoice` so a bad body returns the validation issues instead of throwing or saving, and add tests in `test/invoices.test.ts` for the accepted case and each rejected case.

Input files: package.json, tsconfig.json, src/invoices.ts, test/invoices.test.ts
