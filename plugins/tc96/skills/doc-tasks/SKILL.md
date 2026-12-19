---
name: doc-tasks
description: Writes an ordered, verb-first task list from a story, feature, spec or plan, each task tracing the criteria it enables. Not for the story or feature itself (doc-story, doc-feature) or the design (doc-spec).
model: haiku
effort: medium
argument-hint: "<the decided content, the input files, and the target path or inline>"
when_to_use: "Invoke it with the request as the arguments (what was decided, the input files to read, the target path or inline): it runs in this conversation. If it returns outcome blocked, relay its questions to the person and do not write the document another way."
tags:
  - skill
  - design-docs
  - tasks
rules:
  - DD-CORE
---

# doc-tasks

Writes an ordered task list for an implementer from specified work (a story, feature, spec or plan): small verb-first tasks (`T1`, `T2`…), each tracing the acceptance criteria it enables, with its surface, its dependencies, a parallel marker and a done-when line, grouped in phases and ordered by the dependencies the input states; an order it derives is marked proposed. It is a writer: it reads only the request, the files the request names (the story, feature or spec being broken down) and the template, and never reads the code to find files, estimates or decides the design (`DD-CORE-01`, `DD-CORE-02`). A file path in a task comes from the input and is never opened to check.

## Request

$ARGUMENTS

This skill runs in the current conversation. If the request above is empty, take the decided content, the input files and the target from the conversation; if any of them is missing, return `blocked` and ask for it.

## References

| File | Holds | Read at |
| --- | --- | --- |
| [template.md](references/template.md) | the task list fields and body to copy | step 2 |
| [../../docs/design-docs/writing-contract.md](../../docs/design-docs/writing-contract.md) | gaps (§3), status (§4), the return block (§5) | step 4 |
| project `docs/foundations/` and `docs/stack/` | the rules in force for the prefixes in `rules:`; the plugin note is the fallback | before the first step |

## When this skill stops or hands over

A task list answers one question: in what order is this built, in pieces small enough to finish and prove one at a time? The default path is `tasks.md` beside the source when the source is a file (a feature folder, a spec); inline otherwise.

| Case | Do |
| --- | --- |
| The anchor is missing: the source being broken down, with its acceptance (`DD-CORE-06`); work with no acceptance criteria | Return `blocked` with "what must be true when this is done?" and write nothing. |
| What the user can do, and its criteria | `doc-story` or `doc-feature`. |
| The shapes and design the tasks implement | `doc-spec`. |
| The project's doc for a prefix in `rules:` has another major version, or lists the rule in `local-changes` | Follow the project and report the difference. |

## Steps

1. **Map the criteria.** List every acceptance criterion of the source by ID. Each one must end up enabled by at least one task; a task that enables none is either setup, foundation or polish, or it does not belong. A criterion the input names only by ID, without its text, cannot be traced: write `[GAP: what does AC-NN require? — decides: source owner]` and trace tasks to the behavior the input does describe, never to every criterion at once.
2. **Write.** Copy the template from "Body" down and apply:

   | # | Rule | Why |
   | --- | --- | --- |
   | 1 | One line per task: `- [ ] T<n> [P] [AC-…] <verb-first outcome> — <surface>` | a fixed shape is scannable and greppable |
   | 2 | A task is a vertical slice that can be finished and proved alone; "add the column" and "use the column" in one task when one is useless without the other | a half-slice cannot be verified |
   | 3 | Tests sit inside the task that adds the behavior, never in a final "write tests" task | a task without its proof is not done |
   | 4 | Phases: Setup, Foundation, then one per story or criterion group (the first one is the smallest usable result), then Polish; delete an empty phase | the first phase that ships is visible |
   | 5 | **Depends on** comes from dependencies the input states, or from one task using what another creates; an order you inferred is `(proposed)` | `DD-CORE-04` |
   | 6 | `[P]` only when the task depends on no unfinished task and the input shows it touches a different surface; unknown surface → no `[P]` | two parallel tasks on one file collide |
   | 7 | **Surface** is the file, module, route or screen the input names; unnamed → `[GAP: where does this live? — decides: implementer role]`, or the area in words | the writer never looks it up (`DD-CORE-02`) |
   | 8 | **Done when** is one observable condition, usually the criterion's outcome | a task closes on evidence, not on effort |

3. **Check.**

   | Check | Passes when |
   | --- | --- |
   | Coverage | every acceptance criterion of the source is enabled by at least one task |
   | Shape | every task has an ID, a verb-first outcome, a surface (or gap) and a done-when |
   | Order | no task depends on a later task; no cycle |
   | Parallel | no `[P]` task shares a surface with another `[P]` task of the same phase |
   | No invention | no file path, estimate or design choice appears that the input did not give |
   | Gaps | every gap is inline and again under Open questions; no bracketed hint survived |

## Report

Return the block of the writing contract § 5, then every gap and `(proposed)` item, plus the phases in one line each.

*"Break F02 into tasks. Criteria AC-01 approve from link, AC-02 reject from link, AC-03 expired after 30 days. Spec says: new `status` column on quotes (src/db/schema.ts), route POST /quotes/:id/decision (src/server/quotes.route.ts), page src/routes/q.$token.tsx."* Foundation: `T1 [AC-01, AC-02, AC-03] Add quote status with migration — src/db/schema.ts`. Phase AC-01/02: `T2 [P] [AC-01, AC-02] Accept a decision on POST /quotes/:id/decision, with tests — src/server/quotes.route.ts` (depends on T1); `T3 [P] [AC-01, AC-02] Approve and reject buttons on the quote page, with component test — src/routes/q.$token.tsx` (depends on T1; T2 and T3 touch different surfaces, so both carry `[P]`). Phase AC-03: `T4 [AC-03] Refuse decisions on quotes older than 30 days, with boundary tests — src/server/quotes.route.ts` (depends on T2). Outcome `complete`.
