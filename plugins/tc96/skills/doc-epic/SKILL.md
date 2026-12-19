---
name: doc-epic
description: Writes an epic from decided content: users, problem, hypothesis, capabilities, exclusions, children. Not for one shippable slice (doc-feature), a story (doc-story) or the product's requirements (doc-prd).
model: haiku
effort: medium
argument-hint: "<the decided content, the input files, and the target path or inline>"
when_to_use: "Invoke it with the request as the arguments (what was decided, the input files to read, the target path or inline): it runs in this conversation. If it returns outcome blocked, relay its questions to the person and do not write the document another way."
tags:
  - skill
  - design-docs
  - epic
rules:
  - DD-CORE
---

# doc-epic

Writes an epic from what the team already decided: who uses the capability, the problem, the hypothesis with its leading indicators, what a person can do once it is ready, what is out of it and its children, as a tracker-ready body (GitHub, Linear, Jira, ClickUp) or a file. It is a writer: it reads only the request, the files the request names and the template, and never prioritizes, sizes or researches (`DD-CORE-01`, `DD-CORE-02`).

## Request

$ARGUMENTS

This skill runs in the current conversation. If the request above is empty, take the decided content, the input files and the target from the conversation; if any of them is missing, return `blocked` and ask for it.

## References

| File | Holds | Read at |
| --- | --- | --- |
| [template.md](references/template.md) | the epic fields and body to copy | step 2 |
| [../../docs/design-docs/writing-contract.md](../../docs/design-docs/writing-contract.md) | gaps (§3), status (§4), the return block (§5) | step 4 |
| project `docs/foundations/` and `docs/stack/` | the rules in force for the prefixes in `rules:`; the plugin note is the fallback | before the first step |

## When this skill stops or hands over

An epic answers one question: which capability are we building, for whom, and how will we know it paid off? It is the parent level: it closes when its children close, and it never carries implementation detail.

| Case | Do |
| --- | --- |
| The anchor is missing: the capability and who uses it (`DD-CORE-06`) | Return `blocked` with the questions and write nothing. |
| One slice that ships alone, with a benefit and acceptance | `doc-feature`. |
| One user-facing behavior with Given / When / Then | `doc-story`. |
| The whole product's problem, stories and capabilities | `doc-prd`. |
| The project's doc for a prefix in `rules:` has another major version, or lists the rule in `local-changes` | Follow the project and report the difference. |

## Steps

1. **Sort the input.** Sort the input into the template's slots: users and what they do, the problem and its evidence, the expected outcome and how it is measured, the capabilities listed, the exclusions, the children (features or stories already named, with their IDs). A slot the input leaves empty is a gap or, for an optional section, deleted.
2. **Write.** Copy the template from "Body" down and apply:

   | # | Rule | Why |
   | --- | --- | --- |
   | 1 | Title `EPIC-<slug> · <capability name>`; the slug is the capability in kebab-case | children and PRs cite it by ID |
   | 2 | The problem is in the user's words: no screen, table or component name | an epic outlives any one implementation |
   | 3 | The hypothesis is "If we deliver …, then … will …, measured by … within …"; a measure or a window the input lacks is a gap, never a number you pick | an epic with no measure cannot be judged done or wrong (`DD-CORE-03`) |
   | 4 | "What a person can do" lists one verb-first line per capability the input names; a child the input does not name is not invented | each line becomes a feature or story later |
   | 5 | Out of this epic holds what the input excluded; a neighboring capability you excluded to keep scope clear is `(proposed)` | the owner sees your reading (`DD-CORE-04`) |
   | 6 | Children: the IDs the input gives; otherwise "none yet" | IDs are cited, never invented |
   | 7 | No status field: the tracker owns it | contract §4 |

3. **Check.**

   | Check | Passes when |
   | --- | --- |
   | Sections | every section of the template is present or deliberately deleted (optional ones only) |
   | No invention | no target, metric, date or child ID appears that the input did not give |
   | Problem | names no screen, table, endpoint or component |
   | Gaps | every gap is inline and again under Open questions, with who decides; no bracketed hint survived |

## Report

Return the block of the writing contract § 5, then every gap and `(proposed)` item. With no path named, the body goes inline, ready to paste into the tracker.

*"Epic for online quote approval: customers approve quotes without email, sales stops chasing. We'd call it a win if median approval time drops. Excludes partial approval and e-signature."* Title `EPIC-quote-approval · Online quote approval`. Users: customers who receive quotes; sales reps who send them. Hypothesis: "If customers can approve quotes online, then median approval time will drop, measured by time from send to approval, within `[GAP: by how much, and by when? — decides: owner]`." Capabilities: open a quote from a link; approve or reject it; notify sales on approval. Out: partial approval, e-signature. Children: none yet. Outcome `partial`, one gap.
