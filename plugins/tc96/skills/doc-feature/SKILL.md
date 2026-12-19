---
name: doc-feature
description: Writes the next shippable slice as a feature: deliverable, benefit hypothesis, Given/When/Then criteria, provides/consumes, exclusions. Not for the epic (doc-epic), a story (doc-story), design (doc-spec) or steps (doc-tasks).
model: haiku
effort: medium
argument-hint: "<the decided content, the input files, and the target path or inline>"
when_to_use: "Invoke it with the request as the arguments (what was decided, the input files to read, the target path or inline): it runs in this conversation. If it returns outcome blocked, relay its questions to the person and do not write the document another way."
tags:
  - skill
  - design-docs
  - feature
rules:
  - DD-CORE
---

# doc-feature

Writes the next shippable slice as a feature: what it delivers, its benefit hypothesis, Given/When/Then acceptance criteria, what it provides to and consumes from other features, what is out of it and its dependencies, as a tracker-ready body or a file. It is a writer: it reads only the request, the files the request names (a PRD, an epic) and the template, and never sizes, prioritizes or designs (`DD-CORE-01`, `DD-CORE-02`).

## Request

$ARGUMENTS

This skill runs in the current conversation. If the request above is empty, take the decided content, the input files and the target from the conversation; if any of them is missing, return `blocked` and ask for it.

## References

| File | Holds | Read at |
| --- | --- | --- |
| [template.md](references/template.md) | the feature fields and body to copy | step 2 |
| [../../docs/design-docs/writing-contract.md](../../docs/design-docs/writing-contract.md) | gaps (§3), status (§4), the return block (§5) | step 4 |
| project `docs/foundations/` and `docs/stack/` | the rules in force for the prefixes in `rules:`; the plugin note is the fallback | before the first step |

## When this skill stops or hands over

A feature answers one question: what slice ships next, what does it deliver, and how do we know it works? It sits between the epic (the capability) and its stories or tasks, and fits one release and one review.

| Case | Do |
| --- | --- |
| The anchor is missing: what it delivers and the benefit expected (`DD-CORE-06`) | Return `blocked` with the questions and write nothing. |
| The capability that groups several features | `doc-epic`. |
| One user-facing behavior, written as a story | `doc-story`. |
| The shapes, interfaces and design of the feature | `doc-spec`. |
| The ordered steps to build it | `doc-tasks`. |
| The project's doc for a prefix in `rules:` has another major version, or lists the rule in `local-changes` | Follow the project and report the difference. |

## Steps

1. **Sort the input.** From a PRD capability, copy what the PRD already says (`CAP-n`, the `AC-*` it satisfies, its priority) and cite it instead of rewording it. A PRD states no dependencies between capabilities, so provides and consumes come only from what the input adds. From free input, sort into: what it delivers, who benefits and how, the stated behaviors, the dependencies, the exclusions.
2. **Write.** Copy the template from "Body" down and apply:

   | # | Rule | Why |
   | --- | --- | --- |
   | 1 | Title is verb-first and names the outcome; when the input gives an ID (`CAP-2`), it leads the title | the board and the PR cite it |
   | 2 | Benefit hypothesis: "We believe [this feature] will [outcome] for [who]; we will know when [measure]"; a measure the input lacks is a gap | a feature with no measurable benefit cannot be judged |
   | 3 | Acceptance criteria are Given / When / Then with an observable outcome, one per stated behavior; reuse the PRD's `AC-NN` IDs when they exist, else number `AC-1`… locally | each becomes a check (`DD-CORE-03`) |
   | 4 | Provides and consumes are in product words, and each consumed item names its provider; when the input states no dependency, write `none` | a consumer without a provider cannot be scheduled |
   | 5 | A behavior you split out to keep the slice small is `(proposed)` under Out of this feature | the owner sees your cut (`DD-CORE-04`) |
   | 6 | No schema, endpoint, file or component name: that is `doc-spec` | a feature describes behavior, not design |
   | 7 | No status field: the tracker owns it | contract §4 |

3. **Check.**

   | Check | Passes when |
   | --- | --- |
   | Criteria | every criterion has an ID and an observable outcome |
   | Dependencies | every consumed item names one provider, or dependencies say `none` |
   | No invention | no metric, target, ID or dependency appears that the input did not give |
   | No design | no technical design leaked in |
   | Gaps | every gap is inline and again under Open questions, with who decides; no bracketed hint survived |

## Report

Return the block of the writing contract § 5, then every gap and `(proposed)` item. With no path named, the body goes inline.

*"Turn CAP-1 from the PRD into a feature card."* The PRD says `CAP-1` "the customer approves or rejects a quote from its link" satisfies `AC-01`–`AC-03`, priority `P0`. Title: `CAP-1 · Customers approve or reject a quote from its link`. Benefit: "We believe online approval will shorten approval time for customers; we will know when median time from send to approval drops"; the PRD's `OBJ-1` gives the measure, so no gap. Criteria: `AC-01`–`AC-03`, copied by ID with their text. Provides and consumes: `none`, since the PRD states no dependency. Outcome `complete`.
