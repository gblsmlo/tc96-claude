---
title: Zod observe
kind: guide
description: "How validation failures are logged and counted. Read when a boundary reports Zod failures."
version: 1.0.0
origin: tc96-claude
local-changes: []
defines: ZOD-OBSERVE
aliases: []
---

# Zod observe

## Contents

- [ZOD-OBSERVE-01 Record validation failures as structured data, never values](#zod-observe-01-record-validation-failures-as-structured-data-never-values)

## ZOD-OBSERVE-01 Record validation failures as structured data, never values

- **`ZOD-OBSERVE-01`** Record each validation failure as structured data (schema name, correlation id, `path` and `code` of each issue) and count it as a metric; never log the values.

Since: zod 4.0. Docs: https://zod.dev/basics#handling-errors

Validation failures at a boundary (API body, webhook, queue message, env vars) are a signal: a
client shipped a bad build, a partner changed a payload, an attacker is probing. A free-text log
line with the prettified error is hard to count and may carry user data. Log which schema failed,
the request or correlation id, and the `path` + `code` of each issue, and count them as metrics.
Leave values out (ZOD-ERROR-03).

### Bad

```ts
const orderCreatedSchema = z.object({ orderId: z.uuid(), totalCents: z.number().int(), email: z.email() });

declare const message: unknown;
declare const logger: { error(msg: string): void };

const r = orderCreatedSchema.safeParse(message, { reportInput: true });
if (!r.success) {
  logger.error(`bad payload ${JSON.stringify(message)}: ${z.prettifyError(r.error)}`);
}
```

The line holds the customer's e-mail and the full payload, has no request id, and cannot be grouped
or alerted on by field.

### Good

```ts
declare const metrics: { increment(name: string, tags: Record<string, string>): void };
declare const logger: { warn(event: string, fields: Record<string, unknown>): void };

// Array indexes become "[]" so items.0.sku and items.7.sku share one metric series.
function pathKey(path: readonly PropertyKey[]): string {
  return path.map((p) => (typeof p === "number" ? "[]" : String(p))).join(".") || "(root)";
}

export function parseAtBoundary<S extends z.ZodType>(
  schemaName: string,
  schema: S,
  input: unknown,
  requestId: string,
): z.ZodSafeParseResult<z.output<S>> {
  const result = schema.safeParse(input);
  if (!result.success) {
    const counts: Record<string, number> = {};
    for (const iss of result.error.issues) {
      const key = `${pathKey(iss.path)}:${iss.code}`;
      counts[key] = (counts[key] ?? 0) + 1;
      metrics.increment("validation_failure", { schema: schemaName, path: pathKey(iss.path), code: iss.code });
    }
    logger.warn("validation_failed", { schema: schemaName, requestId, issueCount: result.error.issues.length, counts });
  }
  return result;
}
```

```ts
declare function parseAtBoundary<S extends z.ZodType>(
  name: string, schema: S, input: unknown, requestId: string,
): z.ZodSafeParseResult<z.output<S>>;
declare const message: unknown;
declare const correlationId: string;

const orderCreatedSchema = z.object({ orderId: z.uuid(), totalCents: z.number().int(), email: z.email() });

const r = parseAtBoundary("OrderCreated", orderCreatedSchema, message, correlationId);
if (r.success) {
  const order = r.data; // typed as { orderId: string; totalCents: number; email: string }
}
```

A failure produces one log event such as
`{ schema: "OrderCreated", requestId, issueCount: 2, counts: { "totalCents:invalid_type": 1, "email:invalid_format": 1 } }`
and one metric increment per issue, all without a single input value.

### Notes

- Keep metric tags low-cardinality: schema name, normalized path and `code` only. Do not tag with
  messages (they change with locale) or with record keys from `z.record` (user-controlled).
- Paths of `unrecognized_keys` issues are the object's path; the unknown key names sit in
  `iss.keys`. Log their count, not the names, if the payload may contain secrets as keys.
- Wrap `safeParseAsync` the same way when the schema has async refinements.
- `z.ZodSafeParseResult<T>` is the exported result type of `safeParse` in 4.6.7.
