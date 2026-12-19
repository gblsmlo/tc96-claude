---
name: doc-story
description: Writes user or job stories from decided behavior, with observable Given/When/Then criteria checked against INVEST. Not for the capability (doc-epic), a shippable slice (doc-feature), steps (doc-tasks) or a defect (doc-bug).
model: haiku
effort: medium
argument-hint: "<the decided content, the input files, and the target path or inline>"
when_to_use: "Invoke it with the request as the arguments (what was decided, the input files to read, the target path or inline): it runs in this conversation. If it returns outcome blocked, relay its questions to the person and do not write the document another way."
tags:
  - skill
  - design-docs
  - story
rules:
  - DD-CORE
---

# doc-story

Writes user stories ("As a / I want / so that", or job stories, "When / I want to / so I can", when the input is about a situation) from decided behavior: context, three to eight observable Given/When/Then criteria, notes, out of scope and a definition of done, checked against INVEST, as tracker-ready bodies or a file. It is a writer: it reads only the request, the files the request names (a PRD, a feature) and the template, and never discovers needs, estimates or reads the code (`DD-CORE-01`, `DD-CORE-02`).

## Request

$ARGUMENTS

This skill runs in the current conversation. If the request above is empty, take the decided content, the input files and the target from the conversation; if any of them is missing, return `blocked` and ask for it.

## References

| File | Holds | Read at |
| --- | --- | --- |
| [template.md](references/template.md) | the story fields and body to copy | step 2 |
| [../../docs/design-docs/writing-contract.md](../../docs/design-docs/writing-contract.md) | gaps (§3), status (§4), the return block (§5) | step 5 |
| project `docs/foundations/` and `docs/stack/` | the rules in force for the prefixes in `rules:`; the plugin note is the fallback | before the first step |

## When this skill stops or hands over

A story answers one question: what can one user do, and how do we know it works? It is the acceptance unit: its criteria are what a test executes.

| Case | Do |
| --- | --- |
| The anchor is missing: the user, the action and the outcome (`DD-CORE-06`). An outcome the input does not give ("so that ...") is a gap, not a guess: the reason is what lets the team negotiate the solution | Return `blocked` with the questions when nothing of the anchor is given; a missing outcome only is a gap. |
| The capability above it | `doc-epic`. |
| A slice with a benefit hypothesis and dependencies | `doc-feature`. |
| The steps to build a story | `doc-tasks`. |
| Something that worked and broke | `doc-bug`. |
| The project's doc for a prefix in `rules:` has another major version, or lists the rule in `local-changes` | Follow the project and report the difference. |

## Steps

1. **Pick the form.**

   | The input describes... | Form |
   | --- | --- |
   | a role that wants something | **user story**: As a [role], I want [action], so that [outcome] |
   | a situation that triggers a need, any role | **job story**: When [situation], I want to [motivation], so I can [outcome] |

   Several behaviors in one request are one story each. A behavior too large for one story (several workflow steps, several business rules, several user types) is split by workflow step, rule, data variation or happy/unhappy path, never by technical layer, and each split is `(proposed)`.
2. **Write.** Copy the template from "Body" down, once per story, and apply:

   | # | Rule | Why |
   | --- | --- | --- |
   | 1 | Title is verb-first and names what the user gets; the input's ID (`US-1`) leads it | the board and the tasks cite it |
   | 2 | Criteria are Given / When / Then with an outcome a test can observe ("sees", "receives", "is refused"), never an internal state | a criterion with nothing to observe cannot be proved |
   | 3 | One criterion per behavior the input states, three to eight per story; reuse the PRD's `AC-NN` IDs, else number `AC-1`… | the criteria are the story's contract |
   | 4 | A refusal, permission or empty case the input states becomes a criterion; one it does not state is not invented, at most a gap when the input hints at it ("only managers…" with no rule for the others) | `DD-CORE-03` |
   | 5 | A limit the input states (a number, a date, a role) is written with its boundary explicit; an open side is a gap | the edge is where a developer stops |
   | 6 | No screen layout, endpoint, table or component: the story says what, not how | keeps it negotiable |
   | 7 | Out of this story holds what the input excluded; an exclusion you add is `(proposed)` | an unmarked exclusion reads as a decision (`DD-CORE-04`) |
   | 8 | No status or estimate: the tracker and the team own them | contract §4 |

3. **Check INVEST.** Read each story once against INVEST. A failure is reported, not fixed by inventing:

   | Letter | Fails when | Then |
   | --- | --- | --- |
   | Independent | it only works after a later story | note the dependency under Notes |
   | Valuable | the outcome is a technical step, not a user gain | gap: "what does the user get?" |
   | Small | more than eight criteria, or several workflow steps | split, `(proposed)` |
   | Testable | a criterion has no observable outcome | rewrite it observable, or gap |

4. **Check.**

   | Check | Passes when |
   | --- | --- |
   | Form | every story has role (or situation), action and outcome |
   | Criteria | three to eight, each Given / When / Then with an observable outcome and an ID |
   | No invention | no behavior, limit or rule appears that the input did not state |
   | Gaps | every gap is inline and again under Open questions, with who decides; no bracketed hint survived |

## Report

Return the block of the writing contract § 5, then every gap and `(proposed)` item, one line per story. With no path named, the bodies go inline.

*"Story: a customer approves a quote from the emailed link. They can't approve an expired quote (30 days). The rep gets an email when it's approved."* One user story: "As a customer, I want to approve a quote from its link, so that [GAP: what do they get — faster delivery, a confirmed price? — decides: product owner]". Criteria: `AC-1` given a valid link, when they approve, then they see the quote marked approved; `AC-2` given a quote sent 30 days ago, when they open the link, then they see it has expired and cannot approve, with `[GAP: is day 30 itself still valid? — decides: product owner]`; `AC-3` given an approval, when it is saved, then the sales rep who sent the quote receives an email. Outcome `partial`, two gaps.
