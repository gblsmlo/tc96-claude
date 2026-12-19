---
name: doc-spec
description: Writes one feature's technical design as a Draft spec from decisions already made: provided and consumed shapes, invariants, errors, boundary decisions. Not for requirements (doc-prd), a lasting decision (doc-adr) or steps (doc-tasks).
model: sonnet
effort: high
argument-hint: "<the decided content, the input files, and the target path or inline>"
when_to_use: "Invoke it with the request as the arguments (what was decided, the input files to read, the target path or inline): it runs in this conversation. If it returns outcome blocked, relay its questions to the person and do not write the document another way."
tags:
  - skill
  - design-docs
  - spec
rules:
  - DD-CORE
---

# doc-spec

Writes one feature's technical design as a Draft spec from decisions already made: summary, goals and non-goals, what it consumes and from whom, what it provides with an exact shape, invariants and errors a consumer can code against, the code facts the caller supplied, boundary decisions, alternatives, cross-cutting concerns, an optional UX section and open gaps. It is a writer: it reads only the request, the files the request names (the PRD, the providers' specs, repo-search facts someone else gathered) and the template, and never reads the codebase, explores options or chooses the design (`DD-CORE-01`, `DD-CORE-02`). Facts about existing code arrive in the input with their `file:line`; a citation is copied as given and never opened to check. A spec the input only mentions is a gap, not a file to find.

## Request

$ARGUMENTS

This skill runs in the current conversation. If the request above is empty, take the decided content, the input files and the target from the conversation; if any of them is missing, return `blocked` and ask for it.

## References

| File | Holds | Read at |
| --- | --- | --- |
| [template.md](references/template.md) | the spec fields and body to copy | step 2 |
| [../../docs/design-docs/writing-contract.md](../../docs/design-docs/writing-contract.md) | gaps (§3), status (§4), the return block (§5) | step 4 |
| project `docs/foundations/` and `docs/stack/` | the rules in force for the prefixes in `rules:`; the plugin note is the fallback | before the first step |

## When this skill stops or hands over

A spec answers one question: what does this feature expose and consume, and how is it built at its boundaries? The default path is the one the caller names, or inline. In the delivery flow, the seams between layers live in the delivery plan's layer files, not in a `spec.md`.

| Case | Do |
| --- | --- |
| The anchor is missing: what the feature provides or changes (`DD-CORE-06`) | Return `blocked` with the questions and write nothing. |
| Why the feature exists and its acceptance criteria | `doc-prd` or `doc-feature`. |
| A decision other features will depend on after this one ships | `doc-adr`, cited here as `ADR-NNNN`. |
| The ordered steps and files to build it | `doc-tasks`. |
| The project's doc for a prefix in `rules:` has another major version, or lists the rule in `local-changes` | Follow the project and report the difference. |

## Steps

1. **Sort the input.** Sort into: goals and non-goals; each provided item with whatever shape the input gives; each consumed item and its provider; facts about existing code (with their `file:line`); decisions and their reasons; alternatives that were weighed; security, privacy, observability and migration notes; UX flow and states, if any.
2. **Write.** Copy the template from "Body" down and apply:

   | # | Rule | Why |
   | --- | --- | --- |
   | 1 | Each provided item gets a shape a consumer can code against (type or schema, route with method, status codes and body, event name and payload) from the input; a field, status or type the input leaves open is a gap, never a plausible guess | a guessed shape is coded against and breaks later (`DD-CORE-03`) |
   | 2 | Each provided item lists its invariants and the errors a consumer sees; invariants come from the input, each worded so a test can prove it | the contract checks prove these |
   | 3 | Each consumed item names its provider and where its shape is defined (the provider's spec section, or the `file:line` the input gave) | a consumer without a source codes against a guess |
   | 4 | "What already exists" holds only facts the input supplied, each with its `file:line`; none supplied → `none supplied` | the writer does not search (`DD-CORE-02`) |
   | 5 | Boundary decisions: one line each, decision and reason, from the input; a decision the input marks as lasting beyond this feature is flagged "→ ADR" | `doc-adr` records it |
   | 6 | Alternatives considered: only those the input weighed, each with why it lost; delete the section when none | no straw men |
   | 7 | Non-goals are written, not implied; cross-cutting and UX sections are deleted when the input does not touch them | contract §6 |
   | 8 | No step order, file list or command: that is `doc-tasks` | one question per document |
   | 9 | `status: Draft`; delete every bracketed hint | `DD-CORE-07` |

3. **Check.**

   | Check | Passes when |
   | --- | --- |
   | Provided items | each has a shape, invariants and errors (or gaps for each open part) |
   | Consumed items | each names one provider and where its shape lives |
   | No invention | no field, status code, type, `file:line` or decision appears that the input did not give |
   | Scope | non-goals present; no build steps leaked in |
   | ADR flags | decisions flagged "→ ADR" are listed in the return |
   | Gaps | every gap is inline and again under Open gaps, with who decides; status is `Draft` |

## Report

Return the block of the writing contract § 5, then every gap and `(proposed)` item, plus every decision flagged "→ ADR".

*"Spec for quote approval. Provides: POST /quotes/:id/decision with body {decision: 'approve'|'reject'}, 200 with the quote, 410 if expired, 409 if already decided; emits `quote.approved` with quoteId and approvedAt. Consumes the signed link token from the quote-link spec. Facts: quotes table has no status column (src/db/schema.ts:40). Decision: links are signed, not stored — we want that for every future link."* Provides: the route with its body and three statuses, the event with its payload; the auth on the route is not stated, so `[GAP: who may call it — anyone with the token, or a session too? — decides: software-architect]`. Consumes: the token, from the quote-link spec. Existing: the schema fact with its line. Boundary: "links are signed, not stored" → ADR. Outcome `partial`; the return lists the ADR flag.
