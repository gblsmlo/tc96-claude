---
id: ZOD-PARSE-04
title: Parse once at the boundary and pass typed data inward
since: "4.0"
docs:
  - https://zod.dev/basics
---

# Parse once at the boundary and pass typed data inward

Zod gives the most value at the point where data enters the program from somewhere you do not
control. Parse there, once, and let the rest of the code take the inferred type. If inner
functions accept `unknown` or `any` and re-parse (or skip parsing), you get duplicated work,
inconsistent error handling, and places where unchecked data slips through.

## Bad

```ts
declare function sendEmail(to: string, body: string): Promise<void>;

export async function notifyCustomer(payload: any) {
  // no check: payload.email may be undefined or a number
  await sendEmail(payload.email, `Order ${payload.orderId} shipped`);
}

export async function onMessage(raw: string) {
  await notifyCustomer(JSON.parse(raw)); // `any` flows inward unchecked
}
```

A malformed message reaches `sendEmail` with a wrong value, far from where it came in.

## Good

```ts
const orderShippedSchema = z.object({ orderId: z.string(), email: z.email() });
type OrderShipped = z.infer<typeof orderShippedSchema>;
declare function sendEmail(to: string, body: string): Promise<void>;

export async function notifyCustomer(event: OrderShipped) {
  await sendEmail(event.email, `Order ${event.orderId} shipped`);
}

export async function onMessage(raw: string) {
  let json: unknown;
  try { json = JSON.parse(raw); } catch { return { ack: false, reason: "invalid JSON" }; }
  const result = orderShippedSchema.safeParse(json);
  if (!result.success) return { ack: false, reason: z.prettifyError(result.error) };
  await notifyCustomer(result.data);
  return { ack: true };
}
```

The consumer validates once; `notifyCustomer` takes a typed event and has no checks of its own.

## Notes

| Boundary | Where to parse | Usual method |
| --- | --- | --- |
| HTTP request (body, query, params) | Top of the route handler or in validation middleware | `safeParse`, reply with the error response the HTTP contract sets |
| Env vars | One module loaded at startup, export the result | `parse` (crash at boot) |
| Form submit | Submit handler, before any API call | `safeParse`, map errors to fields |
| `fetch` response from another service | Right after `await res.json()` in the client wrapper | `safeParse`, treat failure as an upstream error |
| Queue / webhook message | Consumer entry, before any side effect | `safeParse`, reject or dead-letter on failure |
| `localStorage` / files / DB JSON columns | Where the value is read | `safeParse`, fall back or migrate |

- Query strings and env vars are strings: check the text, then coerce
  (`z.string().trim().min(1).pipe(z.coerce.number<string>().int())`), and use `z.stringbool()` for
  flags. Why a bare `z.coerce.number()` is wrong there: ZOD-SCHEMA-03 (schema-coercion-pitfalls.md).
- Data produced by your own typed code does not need re-parsing inside the program.
