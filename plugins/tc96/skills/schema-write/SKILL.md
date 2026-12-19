---
name: schema-write
description: Writes a capability's schemas schema-first — decides each schema's kind and place, writes the contract (input, answer, refusals, types, drift tests) and hands tool code to zod, drizzle-zod or elysia-schema. Verdicts: schema-review.
tags:
  - skill
  - schema
  - contract
  - zod
  - architecture
rules:
  - DF@^1
  - DF-MONO@^1
  - ELYSIA-TYPE
  - SCH@^1
---

# schema-write

Write the schemas of one capability in the order Schema First sets: decide
the kind and place of each schema, write the contract before any route,
server function, table change or screen, and derive every other schema
from it or from the table. The contract is written here: one Zod schema
per command for what a caller sends, what it gets back and each refusal,
in the file every side imports, with every type derived from it. A
derived schema (transport, table, form, function input, external) is
decided here and coded by its tool skill. Prove it with schema and type
tests and an import check, and hand the drift tests against the table and
the route to whoever builds them when those do not exist yet. A
capability is a permanent area of what the product does (`invoices`); the
spec is the story or feature the request names.

## References

Read the section a step names, whole, when the step is reached. The rules
are Schema First's (`SCH-*`); the files below say how this skill applies
them.

| File | Holds | Read at |
| --- | --- | --- |
| [Schema First](../../docs/schema-first/README.md) | the kinds of schema and where each lives (§ 2), the order (§ 3), the one source (§ 4), input and output (§ 5), value and transport (§ 6), the entry (§ 7), drift (§ 8), change (§ 9), proofs (§ 10), the `SCH-*` table (§ 11) | step 2 (§ 2), step 4 (§§ 4-7), step 5 (§ 10), entry "Change a schema already in use" (§ 9) |
| [project.md](references/project.md) | what to read in the project, what needs the person's yes, the report | step 1 (§§ 1-2), § Report (§ 3) |
| [shape.md](references/shape.md) | the commands table; how a contract writes input, answer, refusals and types | step 3 (§ 1), step 4 (§§ 2-5) |
| [placement.md](references/placement.md) | the contract file by project shape | step 3 |
| [proofs.md](references/proofs.md) | the five proofs: file, cases, when each is written | step 5 |
| [example-contract.md](references/example-contract.md) | a whole contract with its schema and type tests, executed | step 4, step 5 |
| [example-drift.md](references/example-drift.md) | the drift tests against a Drizzle table and an Elysia route, executed and seen failing | step 5 |
| `scripts/check_entry.py` | proof 3: the entry reaches only Zod (`SCH-05`) | step 5 |
| `../zod/SKILL.md` § Steps, step 3 | the Zod rule each field needs | step 4 |
| `../zod-review/scripts/zod_scan.py` | the Zod scan; options and exit codes in zod-review's SKILL.md § References | step 5 |
| project `docs/foundations/` and `docs/stack/` | the rules in force for the prefixes in `rules:`; the plugin note is the fallback | before the first step |

## When this skill stops or hands over

| Case | Do |
| --- | --- |
| A question only ("where does the contract of `billing` live?", "is a form schema a copy?") | Answer from the Schema First section and `SCH-*` ID that decide it, plus project.md § 1 rows for a place. Write nothing. |
| A verdict on existing schemas | `schema-review`. |
| Kind 2 of Schema First § 2: the route's schemas, coercion of params and query, the 422 handler | Decide the wrapped contract value here (§ 6), then `elysia-schema`. |
| Kind 3: the schemas generated from a table | Decide what the caller may set and see here (§ 5), then `drizzle-zod`. |
| Kind 4: a form's schema derived from the contract | Name the picked fields here (§ 4), then `react-form`, then `react-hook-form` or `tanstack-form`. |
| Kinds 5 and 6: a server function's input; env, a provider's answer, a webhook | `zod`. |
| The method, the status of a refusal, whether a write takes an idempotency key | `http-contract`, then come back to step 4. |
| The outcome classes, the refusal names and their statuses | Data Flow ([README](../../docs/data-flow/README.md) § 3, [monorepo.md](../../docs/data-flow/monorepo.md) § 5); never decided here. |
| The typed client over the route | `elysia-eden`. |
| Use-cases, refusals, gateways: the rest of the capability's code | Not this skill. The contract is only `<c>.contract.ts`, the shared kernel's contract and their tests. |
| A case in project.md § 2 | Ask with its text and wait. |
| `python3` is missing or older than 3.8 | Proof 3 by hand: read every import of the entry and of each relative file it reaches, and apply Schema First § 7. The Zod check of project.md § 1 by hand as zod's project.md § 1 says. The Zod scan is `not run`. |
| The project's doc for a prefix in `rules:` has another major version, or lists the rule in `local-changes` | Follow the project and report the difference. |

## Steps

| Request | Run |
| --- | --- |
| Write the schemas of a story or a feature | steps 1 to 5, then § Report |
| A single derived schema (a form, a route, a table's schemas) | steps 1 and 2, then hand over by the table above |
| Change a schema already in use | step 1, Schema First § 9, steps 2 to 5, § Report |
| Write the proofs of an existing contract | steps 1 and 5, then § Report |

1. **Read the project.** Do project.md § 1 and write down each fact. A
   case of project.md § 2 is asked before step 2.
2. **Name each schema's kind.** For every shape the spec touches, walk
   Schema First § 2 in order; the first yes is its kind and its place
   (`SCH-01`). Only kind 1 is written by this skill; for each other kind,
   write down its source and how it derives (§ 4) and hand it over after
   step 4.
3. **List the commands and place the contract.** Fill the table of
   shape.md § 1 from the spec, one row per thing a caller may do. A cell
   the spec does not settle is a question (project.md § 2). Pick the
   contract file and its entry with placement.md § 1.
4. **Write it.** In the shared kernel's contract (placement.md § 1), add
   what it lacks of `problem`, `version` and
   `idempotencyKey`. In the capability's contract, per command, the input
   (shape.md § 2), the answer (§ 3), the refusals (§ 4) and the exported
   types (§ 5). Each field takes the Zod rule its row in zod's step 3
   names; a name or a version comes from zod's references, never from
   memory. Add the `./contract` entry to the package's `exports` when it
   is missing.
5. **Prove it.**

   `<contract files>` are the contract files this task created or changed:
   the capability's and the shared kernel's.

   | Check | How | Passes when |
   | --- | --- | --- |
   | Proofs 1 and 2 | proofs.md §§ 1-2, run with the test command of `../zod/references/project.md` § 2 | as proofs.md says |
   | Types | the type check command of `../zod/references/project.md` § 2 | exit 0 |
   | Proof 3 | proofs.md § 3 on `<contract files>` | exit 0 |
   | Zod scan | `python3 ${CLAUDE_SKILL_DIR}/../zod-review/scripts/zod_scan.py <contract files>` | no `high` line; each `candidate` read, then fixed or named in the report |
   | Proofs 4 and 5 | proofs.md §§ 4-5, when the table or the route exists | as proofs.md says; when it does not exist, an `Owed` line in the report |

   A check that cannot run goes into the report as `not run`, with why.

## Report

As project.md § 3 says, with one more line after `Contract`:
`Kinds: <shape> — <kind> — <source> — handed to <skill>` for each schema
of step 2 that is not the contract.

---

## Links

- [../zod/references/project.md](../zod/references/project.md)
