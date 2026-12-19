---
name: doc-prd
description: Writes, revises or amends .specs/PRD.md from decided product content: problem, objectives, stories, criteria, capabilities, traceability. Not for design (doc-spec), a lasting decision (doc-adr) or tracker items (doc-epic/feature/story).
model: sonnet
effort: high
argument-hint: "<the decided content, the input files, and the target path or inline>"
when_to_use: "Invoke it with the request as the arguments (what was decided, the input files to read, the target path or inline): it runs in this conversation. If it returns outcome blocked, relay its questions to the person and do not write the document another way."
tags:
  - skill
  - design-docs
  - prd
rules:
  - DD-CORE
---

# doc-prd

Writes, revises or amends `.specs/PRD.md` from product decisions already made: summary, sourced problem, audience, objectives with metric and target, user stories with PRD-wide Given/When/Then criteria, capabilities with the criteria each satisfies and its priority, out of scope and two-way traceability. It is a writer: it reads only the request, the files the request names, the template, the rules and `.specs/PRD.md` when it exists, and never researches users, reads the code, decides scope or cuts the delivery (`DD-CORE-01`, `DD-CORE-02`). Anything it derives is marked proposed; a fact the PRD needs and the input lacks is a gap, never an invented number.

## Request

$ARGUMENTS

This skill runs in the current conversation. If the request above is empty, take the decided content, the input files and the target from the conversation; if any of them is missing, return `blocked` and ask for it.

## References

| File | Holds | Read at |
| --- | --- | --- |
| [template.md](references/template.md) | the PRD fields and body to copy | step 3 |
| [rules.md](references/rules.md) | the `DOC-PRD-*` and `SDD-PRD-*` rules, lifecycle, limits in the input | steps 1, 3 and 4 |
| [../../docs/design-docs/writing-contract.md](../../docs/design-docs/writing-contract.md) | gaps (§3), status (§4), the return block (§5) | step 5 |
| project `docs/foundations/` and `docs/stack/` | the rules in force for the prefixes in `rules:`; the plugin note is the fallback | before the first step |

## When this skill stops or hands over

The PRD answers one question: what are we building, and why, as which capabilities, proved by which acceptance criteria? One per product. It carries no delivery cut: layers, order and size are the delivery plan's (`SDD-PRD-04`).

| Case | Do |
| --- | --- |
| The anchor is missing: the problem and who has it (`DD-CORE-06`) | Return `blocked` with the questions and write nothing. |
| The layers, their order, size and the seams between them | The delivery plan. |
| A technical design as a standalone document | `doc-spec`. |
| A technical decision that outlives the delivery | `doc-adr`. |
| A capability, feature or story as a tracker item | `doc-epic`, `doc-feature`, `doc-story`. |
| A fix or refactor that changes no product behavior | No PRD change: `doc-bug` or `doc-tasks`. |
| The project's doc for a prefix in `rules:` has another major version, or lists the rule in `local-changes` | Follow the project and report the difference. |

## Steps

1. **Pick the mode.** Read only the status line of `.specs/PRD.md` (or the path the caller named) and of its last amendment:

   | The file... | Write |
   | --- | --- |
   | does not exist | the file, from the template |
   | is `Draft` or `In review` | a revision of that draft |
   | is `Approved` | a dated amendment at the end; the approved text is never rewritten (`SDD-PRD-06`) |

2. **Sort the input.** Sort what the input says into the template's slots: problems and their evidence, audience, objectives and targets, stories, stated limits (numbers, dates, roles), the capabilities and their priority, non-goals. Anything a required slot needs and the input lacks is a gap with who decides it (`DD-CORE-05`).
3. **Write.** Copy the template from "Body" down and apply:

   | # | Rule | Why |
   | --- | --- | --- |
   | 1 | Every claim about users or the problem carries the source the input gave, or is labeled `(hypothesis)` | an unsourced claim is a guess (`DD-CORE-03`) |
   | 2 | Every objective has a metric and a target; a target the input does not give is a gap, never a number you pick | a goal with no measure is a wish (`DOC-PRD-02`) |
   | 3 | Number acceptance criteria across the PRD (`AC-01`…), each a Given / When / Then with an observable outcome | each becomes a check someone must prove (`SDD-PRD-03`) |
   | 4 | Every limit the input states (a number, a duration, a role) appears in a criterion with its boundary explicit; an open side of it (inclusive? which time zone? what after?) is a gap | the question that stops a developer mid-code is the limit's edge |
   | 5 | Each capability is one sentence of what a person can do, names the `AC-*` it satisfies and its priority; every `AC-*` belongs to at least one capability | the delivery plan maps checks to these (`SDD-PRD-02`) |
   | 6 | A capability or priority the input did not state is yours: mark it `(proposed)` | the owner must see it was your reading (`DD-CORE-04`) |
   | 7 | No delivery cut (layers, order, waves, size, what one capability provides another), even when the input offers one; an order or dependency the input states stays out of the file and is listed in the return | that is the delivery plan's (`SDD-PRD-04`) |
   | 8 | Fill Traceability both ways: every `PO-*` and `OBJ-*` to its capabilities, every capability to at least one item | `SDD-PRD-05` |
   | 9 | Out of Scope holds only what the input excluded, plus what you left out and say why | `DOC-PRD-01` |
   | 10 | No schema, API contract or service boundary; capabilities stay in product words | that is the delivery plan's or an ADR's (`DOC-PRD-03`) |
   | 11 | `status: Draft`; delete every bracketed hint | `DD-CORE-07` |

4. **Check.**

   | Check | Passes when |
   | --- | --- |
   | Sections | present and in order (`SDD-PRD-01`) |
   | No invention | no number, source, target or decision appears that the input did not give (`DD-CORE-03`) |
   | Capabilities | every capability names its `AC-*` and priority; every `AC-*` belongs to a capability (`SDD-PRD-02`) |
   | Criteria | every criterion has an `AC-NN` and an observable outcome (`SDD-PRD-03`) |
   | No delivery cut | no layer, order, wave, size or provides/consumes cut appears (`SDD-PRD-04`) |
   | Traceability | holds both ways (`SDD-PRD-05`) |
   | Gaps | every gap is inline and again under Open gaps, with who decides (`DD-CORE-05`) |
   | No design | no technical design leaked in; no bracketed hint survived (`DOC-PRD-03`) |
   | Status | `Draft`, or the amendment's (`DD-CORE-07`) |

## Report

Return the block of the writing contract § 5 (outcome, path, status, one sentence, open gaps and `(proposed)` items), plus the capabilities in one line each and any order or dependency the input stated, for the delivery plan. Not the file's content. The owner's explicit "approve" moves `Draft` to `Approved` in one field edit; "change" means a revision from the owner's words; silence moves nothing.

*"We want customers to approve quotes online. Support says approvals stall about 3 days. Quotes expire after 30 days. Sales wants to know when a quote is approved."* No PRD exists. `PO-1` "approvals stall about 3 days", source: support. `OBJ-1` "time to approval", target: `[GAP: target approval time — decides: owner]`. `US-1` with `AC-01`–`AC-04`, `US-2` (sales is told) with `AC-05`; the 30-day limit becomes `AC-04` "given a quote sent 30 days ago, when the customer opens it, then they see it expired", and its open side becomes `[GAP: is day 30 inclusive, and in whose time zone? — decides: owner]`. Capabilities, all `(proposed)`: `CAP-1` the customer approves or rejects a quote from its link (`AC-01`–`AC-04`, P0), `CAP-2` sales is notified when a quote is approved (`AC-05`, P1). No layers and no order: the delivery plan cuts those. Return: path, `Draft`, two capabilities, two gaps.
