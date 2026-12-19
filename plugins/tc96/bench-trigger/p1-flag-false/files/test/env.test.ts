import { expect, test } from "bun:test";
import { loadEnv } from "../src/env";

test("loads a complete env", () => {
  const env = loadEnv({ PORT: "8080", FEATURE_BETA: "true", DATABASE_URL: "postgres://localhost/app" });
  expect(env.PORT).toBe(8080);
  expect(env.FEATURE_BETA).toBe(true);
});
