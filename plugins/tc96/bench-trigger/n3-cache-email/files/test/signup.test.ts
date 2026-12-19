import { expect, test } from "bun:test";
import { validateSignup } from "../src/signup";

test("accepts a valid sign-up", () => {
  const r = validateSignup({ email: "new@example.com", password: "s3cret-pass", confirmPassword: "s3cret-pass" });
  expect(r.ok).toBe(true);
});
