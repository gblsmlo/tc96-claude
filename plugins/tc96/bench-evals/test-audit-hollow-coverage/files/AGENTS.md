# billing

Refunds and invoices of many companies. Bun, no framework. `bun run test` runs the tests, `bun run test --coverage` their coverage.

- `src/refund.ts`: gives money back for a payment.
- `src/invoice.ts`: reads an invoice for the signed-in member.
- `src/callback.ts`: marks a payment as paid when the payment provider calls.
- `src/label.ts`: texts of the screen.
