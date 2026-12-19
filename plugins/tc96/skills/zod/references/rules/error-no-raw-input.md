---
id: ZOD-ERROR-03
title: Never expose or log raw input from validation errors
since: "4.0"
docs:
  - https://zod.dev/error-customization#include-input-in-issues
---

# Never expose or log raw input from validation errors

Request bodies carry passwords, tokens, card numbers and personal data. Zod 4 leaves the rejected
value out of each issue by default; it adds `issue.input` only when you parse with
`reportInput: true`. Turning that on in production, interpolating `iss.input` into messages, or
sending the whole `ZodError` to the client puts that data in responses and log pipelines.

## Bad

```ts
const loginSchema = z.object({ email: z.email(), password: z.string().min(12) });

declare const body: unknown;
declare const log: { warn(msg: string, data: unknown): void };
declare function reply(status: number, payload: unknown): Response;

export function handleLogin(): Response {
  const r = loginSchema.safeParse(body, { reportInput: true });
  if (!r.success) {
    log.warn("login rejected", r.error.issues); // issue.input holds the short password
    return reply(400, r.error);                   // serializes every issue, input included
  }
  return reply(200, { ok: true });
}
```

Run on 4.6.7 with `password: "hunter2"`, `JSON.stringify(r.error)` is
`{"name":"ZodError","message":"[ … \"input\": \"hunter2\" … ]"}`, so the password reaches both the
log line and the response body.

## Good

```ts
const loginSchema = z.object({ email: z.email(), password: z.string().min(12) });

declare const body: unknown;
declare const log: { warn(msg: string, data: unknown): void };
declare function reply(status: number, payload: unknown): Response;

type ClientIssue = { path: string; message: string };

function toClientIssues(err: z.ZodError): ClientIssue[] {
  return err.issues.map((iss) => ({ path: z.core.toDotPath(iss.path), message: iss.message }));
}

export function handleLogin(): Response {
  const r = loginSchema.safeParse(body); // reportInput defaults to false
  if (!r.success) {
    log.warn("login rejected", r.error.issues.map((i) => ({ path: i.path, code: i.code })));
    return reply(400, { errors: toClientIssues(r.error) });
  }
  return reply(200, { ok: true });
}
```

The client gets field paths and messages only, and the log gets paths and codes only.

## Notes

- Confirmed on 4.6.7: without `reportInput`, issue keys are `code`, `path`, `message` plus
  code-specific fields (`minimum`, `expected`, …); with it, `input` is added.
- `reportInput` is a parse option (`ParseContext.reportInput`, default `false`). Keep it for local
  debugging and tests.
- Error functions always receive `iss.input`, even when `reportInput` is off. A message like
  `` `got ${iss.input}` `` copies the value into `message`; do not write that.
- Some issue fields still echo the request: `unrecognized_keys` lists the extra key names, and
  `invalid_value`/`regex` messages quote the allowed values or pattern. Key names are
  attacker-controlled text, so escape them before rendering in HTML.
- `ZodError.message` is the JSON of the issues array, so logging `String(err)` has the same
  content as logging `err.issues`.
