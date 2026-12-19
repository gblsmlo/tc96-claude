---
name: doc-adr
description: Writes one architecture decision already made as a Proposed ADR in .specs/adr/NNNN-<slug>.md, or supersedes an Accepted one. Not for an open choice, one feature's design (doc-spec) or what to build (doc-prd).
model: haiku
effort: medium
argument-hint: "<the decided content, the input files, and the target path or inline>"
when_to_use: "Invoke it with the request as the arguments (what was decided, the input files to read, the target path or inline): it runs in this conversation. If it returns outcome blocked, relay its questions to the person and do not write the document another way."
tags:
  - skill
  - design-docs
  - adr
rules:
  - DD-CORE
---

# doc-adr

Writes one architecture decision that was already made as a numbered ADR in `.specs/adr/NNNN-<slug>.md`, born `Proposed`; a decision that changes becomes a superseding ADR. It is a writer: it reads only the request, the files the request names, the template, the rules and the listing of the ADR folder, and never searches or decides (`DD-CORE-01`, `DD-CORE-02`).

## Request

$ARGUMENTS

This skill runs in the current conversation. If the request above is empty, take the decided content, the input files and the target from the conversation; if any of them is missing, return `blocked` and ask for it.

## References

| File | Holds | Read at |
| --- | --- | --- |
| [template.md](references/template.md) | the ADR body to copy | step 2 |
| [rules.md](references/rules.md) | the `DOC-*` rules, lifecycle, numbering, superseding | steps 1, 3 and 4 |
| [../../docs/design-docs/writing-contract.md](../../docs/design-docs/writing-contract.md) | gaps (§3), status (§4), the return block (§5) | step 5 |
| project `docs/foundations/` and `docs/stack/` | the rules in force for the prefixes in `rules:`; the plugin note is the fallback | before the first step |

## When this skill stops or hands over

An ADR answers one question: what did we decide, and why, in a way that outlives this change? One ADR, one decision; three choices are three ADRs.

| Case | Do |
| --- | --- |
| The decision made (`DD-CORE-06`) is missing: a choice still open, options listed with none chosen, a request to recommend | Return `blocked` with "which option was chosen, and by whom?" and write nothing, by this skill or any other way. |
| One feature's interfaces, data shapes and steps | `doc-spec`. |
| What to build | `doc-prd`. |
| A choice with no real trade-off, easy to reverse | Write no document (`DOC-CORE-02`); say so and stop. |
| The project's doc for a prefix in `rules:` has another major version, or lists the rule in `local-changes` | Follow the project and report the difference. |

## Steps

1. **Number and place.** List `.specs/adr/` (or the folder the caller named) and number the file as rules.md § Numbering and location says; a number the caller gives wins. The slug is the decision in kebab-case: `0005-keep-sessions-in-postgres.md`. Several decisions in one request are one ADR each, numbered in the order given. A decision that replaces an earlier one is a superseding ADR (step 3).
2. **Write.** Copy the template from "Body" down and apply:

   | # | Rule | Why |
   | --- | --- | --- |
   | 1 | One decision, in active voice: "We will ..." | `DOC-ADR-01` |
   | 2 | Name the axis that decided it (state ownership, boundary, contract, distribution or operating cost) from the input's reason | makes decisions comparable years later |
   | 3 | Alternatives are the ones the input weighed, each with the reason it lost; an obvious alternative the input does not mention becomes a gap ("was X considered?"), not a straw man | `DOC-ADR-04`, `DD-CORE-03` |
   | 4 | Consequences include a cost; a cost the input states is copied, an evident one it does not state is written `(proposed)` | `DOC-ADR-04` |
   | 5 | Each invariant the input gives names the test type that proves it at the cheapest level; an invariant with no test type is a gap | the owner must be able to check the decision holds |
   | 6 | `file:line` and links only when the input gives them; delete every bracketed hint | `DD-CORE-02` |
   | 7 | `status: Proposed`; the writer never accepts its own ADR | `DD-CORE-07` |

3. **Supersede, never edit.** An `Accepted` ADR is never edited (`DOC-ADR-02`). Follow rules.md § Superseding: a new ADR with `Supersedes: ADR-NNNN`, the old one changed only in its status line, the old file kept.
4. **Check.**

   | Check | Passes when |
   | --- | --- |
   | One decision | exactly one per file, in active voice (`DOC-ADR-01`) |
   | Name | `NNNN-<slug>.md`, next in sequence (`DOC-ADR-03`) |
   | Substance | every alternative came from the input; consequences include a cost (`DOC-ADR-04`, `DD-CORE-03`) |
   | Frozen | an `Accepted` ADR was not edited beyond its status line (`DOC-ADR-02`) |
   | Gaps | every gap is inline and again under Open questions, with who decides (`DD-CORE-05`) |
   | Status | no bracketed hint survived; status is `Proposed` (`DD-CORE-07`) |

## Report

Return the block of the writing contract § 5, with the one-sentence decision as the summary, then every gap and `(proposed)` item. The owner's explicit "accept" moves `Proposed` to `Accepted`; silence moves nothing.

*"Record it: sessions stay in PostgreSQL, not Redis, because ops does not want another service. Highest ADR is 0004."* File `0005-keep-sessions-in-postgres.md`, `Proposed`. Decision: "We will store sessions in PostgreSQL." Axis: operating cost. Alternative: Redis, lost on "one more service to run" (the input's reason). Costs: none stated, so "(proposed) one extra query per authenticated request". Invariants: none given, so `[GAP: what must stay true, and which test proves it? — decides: software-architect]`. Outcome `partial`.
