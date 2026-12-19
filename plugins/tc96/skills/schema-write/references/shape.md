---
description: What a contract declares per command (input, answer, refusals), how its types are exported, and how an existing contract changes.
---

# Shape

Every rule here is shown in a working contract in
`example-contract.md` § 2. "Schema First" is
[../../../docs/schema-first/README.md](../../../docs/schema-first/README.md),
which owns the `SCH-*` rules; this file says only how a contract writes
them.

## 1 The commands

One row per thing the spec lets a caller do: read, list, create, change,
remove, or run an action. Fill the table before writing a schema; a cell
the spec does not settle is a question (project.md § 2).

| Column | Fill with | Decided by |
| --- | --- | --- |
| Command | `<verb><Entity>`: `renameInvoice`, `listInvoices` | the spec's wording |
| Method and path | `POST /invoices/:id/rename` | `http-contract` step 1 |
| Input | each part the caller sends: params, query, body, idempotency key | § 2 |
| Answer | the schema of the 2xx body, or `none` for a 204 | § 3 |
| Refusals | each refusal the use-case may return | § 4 |

## 2 Input

What an input may hold, what stays out, unknown keys, `expectedVersion`
and defaults: Schema First § 5 "Input" (`SCH-06`). How a value travels:
§ 6 (`SCH-08`). Here, only how the contract writes it:

- One schema per part: `<command>Body`, `<command>Query`. A path param
  reuses the entity's id value (`invoiceId`); the route wraps it
  (Schema First § 2 row 2).
- A body is `z.strictObject`
  (`../../zod/references/rules/schema-unknown-keys.md`).
- A field that also appears in the answer reuses it:
  `title: invoice.shape.title` (`SCH-04`).
- A write that may be retried takes an idempotency key when `http-contract`
  step 3 says so. It travels as the `idempotency-key` header and is
  validated with the shared `idempotencyKey`.
- A date is `z.iso.datetime()`; when both sides want a `Date`, a codec
  (`../../zod/references/rules/pattern-codec.md`).

## 3 Answer

What an answer may hold: Schema First § 5 "Output" (`SCH-07`). Here:

- One schema per resource, named after it (`invoice`).
- A list answers the envelope `{ items, total, hasMore }`
  (`ELYSIA-TYPE-13`; `elysia-schema`, its references/patterns.md § 3).

## 4 Refusals

The classes of outcome, the refusal names, what each means and the status
of each are Data Flow's ([README](../../../docs/data-flow/README.md) § 3,
[monorepo.md](../../../docs/data-flow/monorepo.md) § 5). The contract
only declares them (`DF-09`, `DF-MONO-02`):

- The shared contract declares the error body once, `problem`: RFC 9457
  `type`, `title`, `status`, and an optional `reason` (`HTTP-SPEC-08`;
  `../../http-contract/references/idempotencia-e-erro.md` § Error body).
  The API's refusal map imports it; nothing declares a second one. There
  is no body for invalid input: `invalid` is a failure, answered with the
  validator's 422 and no `reason`.
- Each command declares a closed list of the refusals its use-case may
  return, `<command>Refusal`, a `z.discriminatedUnion('refusal', ...)`
  (`../../zod/references/rules/schema-discriminated-union.md`), picked
  from:

  | Refusal | When the spec says |
  | --- | --- |
  | `forbidden`, with `reason: string` | this person may not act on this object, and may know it exists |
  | `not_found` | the object does not exist, or this person may not learn that it exists |
  | `conflict` | the change carries `expectedVersion` (no extra field: the screen refetches) |
  | one per business refusal, snake case: `invoice_cancelled` | the rule the spec names |

  `unauthenticated` is the boundary's, never a command's refusal.
  `invalid`, `unavailable` and `unexpected` are failures, never listed.
- The contract holds no status. The status and `reason` of each refusal
  are the API's refusal map, `<c>.refusals.ts` (`DF-MONO-06`), built with
  the route; its exhaustive `switch` on `refusal` makes a refusal without
  a status fail the type check.

## 5 Types

Every exported type is derived (`SCH-03`): `z.output`, named after its
schema (`Invoice`); `<Name>Input = z.input<...>` only where the two differ.
Which one a caller and a handler use:
`../../zod/references/rules/parse-infer-types.md`.

## 6 Changing a contract already in use

Schema First § 9 (`SCH-10`). The consumers come from project.md § 1, row
"Consumers, when a contract changes"; the question is project.md § 2.

---

## References

- [example-contract.md](example-contract.md)
- [../../zod/references/rules/schema-unknown-keys.md](../../zod/references/rules/schema-unknown-keys.md)
- [../../zod/references/rules/pattern-codec.md](../../zod/references/rules/pattern-codec.md)
- [../../http-contract/references/idempotencia-e-erro.md](../../http-contract/references/idempotencia-e-erro.md)
- [../../zod/references/rules/schema-discriminated-union.md](../../zod/references/rules/schema-discriminated-union.md)
- [../../zod/references/rules/parse-infer-types.md](../../zod/references/rules/parse-infer-types.md)
