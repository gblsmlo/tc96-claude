---
description: The five proofs of a contract (Schema First § 10; `SCH-05`, `SCH-09`, `SCH-11`), where each test lives, when it is written, and what makes it pass.
---

# Proofs

Proofs 1 to 3 run before the contract is delivered. Proofs 4 and 5 need the
table and the route: when they exist, write them now; when not, they go to
the report as `Owed` (project.md § 3), with their file and assertions.

Every test is seen failing once: break the rule it pins (move a bound,
drop an enum value, remove `.strict`), run it, see it fail, restore.

## 1 The schema accepts and refuses

File: `packages/core/<c>/src/<c>.contract.test.ts`, next to the contract.

| Case | Assertion |
| --- | --- |
| each bound of each field | the value at the bound passes, one past it fails, with the issue's `path` |
| a server-owned field in a body | refused |
| a default or a trim | the parsed value, not only `success` |
| every refusal of a command | accepted |
| a refusal with extra fields (`forbidden`) | refused without them, accepted with them |
| a refusal outside the list | refused |

How to write the tables and assert on issues:
`../../zod/references/testing-schemas.md`.
Example: `example-contract.md` § 3.

## 2 The types are the ones the spec names

Same file. One `expectTypeOf<z.output<typeof <schema>>>().toEqualTypeOf<{...}>()`
per answer schema, and one per input whose `z.input` differs. With
`bun test`, `expectTypeOf` comes from `bun:test`; it fails the type check,
not the run, so the proof is the type check command (project.md § 1).
More forms: `../../zod/references/testing-outputs-and-types.md`
§ Type-level tests.

## 3 The entry reaches only Zod

```bash
python3 ${CLAUDE_SKILL_DIR}/scripts/check_entry.py [--allow <specifier> ...] <contract file> [...]
```

It follows every relative import, `export ... from`, `import()` and
`require` from each file (a `./b.js` specifier finds `b.ts`; `.d.ts` and
`.json` files are read too), skips comments, and prints one line per bare
specifier that is not `zod`, a `zod/` subpath or an `--allow` value. An
import written inside a string literal is still reported: read it and
drop it. Pass `--allow` for each other contract entry the file imports
(`--allow @acme/core-shared/contract`); when unsure, run without it and
add each reported specifier that is a contract entry.

| Exit | Means |
| --- | --- |
| 0 | the entry reaches only Zod and the allowed entries |
| 1 | at least one finding: `<file>:<line>: imports "<specifier>"`, or a relative import it cannot resolve |
| 2 | wrong arguments or a file that does not exist; nothing was checked |

## 4 No drift from the table

File: `packages/infra/database/test/<c>.contract.test.ts` (infra may import
both the table and the contract). Written when the table exists.

| Case | Assertion |
| --- | --- |
| every answer field is stored | each key of the answer schema is a column of `createSelectSchema(<table>)`, or is listed in `notColumns` |
| stored fields have the contract's type | `expectTypeOf<Pick<answer output, Shared>>().toEqualTypeOf<Pick<row output, Shared>>()`, where `Shared` leaves out `notColumns` and `wireFormat` |
| the table holds what the contract accepts | each bound value the contract accepts parses with the table's `createInsertSchema` or `createUpdateSchema`, picked to the same fields |

`notColumns` (computed fields) and `wireFormat` (a `Date` column sent as an
ISO string) are lists in the test, each entry a decision. Example and the
drifts it caught: `example-drift.md` § 1. The generator
calls: `drizzle-zod`.

## 5 No drift from the route

File: the route's test, `apps/api/src/features/<c>/<c>.routes.test.ts`,
through `app.handle` (`elysia-build`). Written when the route exists.

| Case | Assertion |
| --- | --- |
| each status the route declares | the response body parses with the contract schema of that status |
| each refusal of the command | the status and `reason` of the refusal map ([monorepo.md](../../../docs/data-flow/monorepo.md) § 5), and the body parses with `problem` |
| a body the contract refuses | 422 with no `reason`: the failure `invalid` |

The route's schemas are the contract's values, never copies: `body:
renameInvoiceBody`, `response: { 200: invoice, 404: problem, 409: problem, 422: problem }`.
Example: `example-drift.md` § 2.

---

## References

- [../../zod/references/testing-schemas.md](../../zod/references/testing-schemas.md)
- [example-contract.md](example-contract.md)
- [../../zod/references/testing-outputs-and-types.md](../../zod/references/testing-outputs-and-types.md)
- [example-drift.md](example-drift.md)
