import { expect, test } from "bun:test";
import { createInvoice } from "../src/invoices";

test("creates an invoice", () => {
  const r = createInvoice({
    customerId: "c_1",
    currency: "BRL",
    lines: [{ description: "Plan", amount: 10, quantity: 1 }],
    payment: { method: "pix", key: "a@b.com" },
  });
  expect(r.ok).toBe(true);
});
