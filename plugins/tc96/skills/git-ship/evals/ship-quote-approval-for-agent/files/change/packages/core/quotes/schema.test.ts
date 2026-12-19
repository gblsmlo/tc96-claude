import { expect, test } from "bun:test";
import { canApprove, type Quote } from "./schema";

const sent: Quote = { id: "q1", customerEmail: "a@example.com", status: "sent", approvalToken: "t1" };

test("a sent quote is approved with its token", () => {
  expect(canApprove(sent, "t1")).toBe(true);
});

test("a wrong token does not approve", () => {
  expect(canApprove(sent, "nope")).toBe(false);
});
