import { expect, test } from "bun:test";
import { approveFromLink, getQuote, saveQuote } from "./quotes";

test("approveFromLink approves a sent quote", () => {
  saveQuote({ id: "q2", customerEmail: "b@example.com", status: "sent", approvalToken: "t2" });
  expect(approveFromLink("q2", "t2").status).toBe("approved");
  expect(getQuote("q2")?.status).toBe("approved");
});
