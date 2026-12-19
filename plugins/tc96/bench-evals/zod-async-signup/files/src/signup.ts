import { z } from "zod";
import { emailTaken } from "./users";

export const SignupSchema = z
  .object({
    email: z.email(),
    password: z.string().min(8),
    confirmPassword: z.string(),
  })
  .refine(async (b) => !(await emailTaken(b.email)), { message: "Email already registered" })
  .refine((b) => b.password === b.confirmPassword, { message: "Passwords do not match" });

export function validateSignup(input: unknown) {
  const r = SignupSchema.safeParse(input);
  if (!r.success) return { ok: false as const, errors: z.flattenError(r.error) };
  return { ok: true as const, data: r.data };
}
