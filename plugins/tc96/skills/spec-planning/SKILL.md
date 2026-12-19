---
name: spec-planning
description: Plans an epic as documents in the project's docs tree - the brief with market-first requirements, the shared decisions, one spec and task list per story, and three gates. Not for building (delivery) or the test plan (test-plan).
tags:
  - skill
  - planning
  - spec
---

# spec-planning

Write the planning documents of one epic, in the project's `docs/`
tree: the brief, the documents that hold the decisions several stories
share, and one spec and one task list per story. The story spec is the
contract its implementation is checked against.

## References

Read the sections a step names, whole, when the step is reached.

| File | Holds | Read at |
| --- | --- | --- |
| [layout.md](references/layout.md) | the project shape, the capabilities, the tree, the IDs, the statuses, the indexes, the report | step 1 (§§ 1, 3-5, 7), step 3 (§ 2), step 10 (§ 6), step 11 (§ 8) |
| [rules.md](references/rules.md) | how each document is written, where a fact lives, and what needs the person's yes | steps 3 to 10 |
| [build-plan.md](references/build-plan.md) | the `Model:` line, the base, the waves and the `## Build waves` section | step 9 (§§ 1-2), step 10 (§§ 2-4) |
| [gates.md](references/gates.md) | the rows of the three gates, who judges, the verdict, the rounds, and what a correction may add | steps 8, 9, 10 |
| `templates/` | one file per document of layout.md § 3, under the document's own name | steps 4, 6, 9 |
| `scripts/check_specs.py` | the check of one epic folder, below | row 1 of each gate |

`python3 ${CLAUDE_SKILL_DIR}/scripts/check_specs.py [--epic-only] <epic>`
reads one epic folder and changes nothing. `${CLAUDE_SKILL_DIR}` is this
skill's folder, set by Claude Code; `<epic>` is defined in layout.md
§ 3. It needs Python 3.8 or later. `--epic-only` leaves the story
folders out, for the time before they exist. It prints one line per
finding, `file:line: SP-NN message`, then `N findings, M warnings`.
Exit 0 says the files agree with each other; only the gates say the
epic is ready.

| Exit | Means |
| --- | --- |
| 0 | no finding |
| 1 | at least one finding |
| 2 | wrong arguments, or a file of the epic cannot be read; nothing was checked |

| Code | Finding |
| --- | --- |
| `SP-01` | `epic.md` lacks a required section |
| `SP-02` | `## Documents` and the files of the epic disagree, or a document has no row |
| `SP-03` | a story is in the map and has no `spec.md`, or the reverse |
| `SP-04` | the status, `Depends on` or `Covers` of a `spec.md` differs from its row of the map |
| `SP-05` | a decision ID is defined twice, a story cites one that no document defines, or a spec names one that is not under `## Decisions cited` |
| `SP-06` | a `planned` story cites a decision that is not `accepted` |
| `SP-07` | an `accepted` requirement is covered by no story, or a story covers one that is `declined` or not in `## Requirements` |
| `SP-08` | a story has no `AC-<n>:` line, or a number repeats |
| `SP-09` | `## Out of scope` is missing or has no bullet |
| `SP-10` | a `planned` story has an open question, or a `planned` epic has a `proposed` requirement or decision |
| `SP-11` | a status or an origin is not one of layout.md § 5 and rules.md § 2 |
| `SP-12` | `Depends on` names a story that is not in the map, or the stories form a cycle |
| `SP-13` | a folder in `stories/` is not named as layout.md § 3 says |
| `SP-14` | a `planned` story has no `tasks.md`; or a `tasks.md` has no `Model:` line, a criterion with no task, or a task for a criterion that does not exist |
| `SP-15` | a requirement marked `In briefing: no` is not `market`, a `market` row has no source, or an `own` row comes before a `market` row |
| `SP-16` | a `Used by:` line names a story that is not in the map, or a story cites a decision whose `Used by:` does not name it |
| `SP-17` | a decision lacks a labelled line or the table its document asks for (rules.md § 5), or one of them is empty |
| `SP-W1` | warning: text in angle brackets outside backticks, in a file the check read. It never changes the exit code. |

## When this skill stops or hands over

| Case | Do |
| --- | --- |
| A question about a rule ("does the seat limit go in design.md or in the story?") | Answer from rules.md, or from build-plan.md for a task, the base or a wave. When the question names an epic, read that epic's documents first. Ask nothing and write nothing. |
| A request to build a story | `delivery`, with the story's folder. |
| A request for the test plan of a story | `test-plan`, with the story's acceptance criteria. |
| The person cannot say who the epic is for or what they will be able to do | Stop and ask. Never invent it, and never leave it as an open question. |
| The project has no tc96 docs tree | Ask as layout.md § 1 row 3 says. |
| No key is found for a capability | Ask as layout.md § 2 row 4 says. |
| In a monorepo, the owner capability has no `docs/capabilities/<c>/` folder, and the person did not answer "create" at layout.md § 1 row 3 | Stop and give the text of rules.md § 10 row 7. Write nothing. |
| The epic's status is `shipped` or `dropped` | Stop and ask: reopen it, or plan a new epic. |
| `python3 --version` fails or prints a version under 3.8 | Go on. Row 1 of each gate is `not run`, as gates.md § Verdict says. |
| A story that is `active` or `shipped` must change | Stop: it is not rewritten. For a changed decision, give the text of rules.md § 10 row 5; for any other reason, ask whether to add a story. |

## Steps

Enter at the step the request needs; every entry starts with step 1.

| Request | Run |
| --- | --- |
| Plan an epic | steps 1 to 11 |
| Continue an epic that already has documents | step 1, then the first of steps 7, 8, 9, 10 that is not done, and on to 11. Step 7 is done when no requirement or decision is `proposed`; step 8 when the last `A` row of `## Gate log` is `gate A: pass`; step 9 when no story is `draft`; step 10 when the log holds `gate C: pass`. A `proposed` item in an epic whose gate A passed is waiting in gates.md § After the yes: resume at its order 2. |
| Add a story to an existing epic | steps 1, 5 and 6 for that story only; steps 7 and 8 when step 6 wrote a decision; then 9, 10, 11 |
| Change a decision | step 1, rules.md § 9, then steps 10, 11 |
| Review an epic's documents ("are the specs of team-invites ready?") | step 1, then gates.md §§ A, B and C with no edit and no status change, then step 11 |

1. **Read the project.** Do layout.md §§ 1,
   3-5 and 7. Read `docs/design-docs/constitution.md` when it exists.
   Run `python3 --version`.
2. **Get the outcome and the title.** Read them from the request. Who
   the epic is for and what they will be able to do are never
   defaulted: without them, stop as the table above says. A proof of
   the outcome the request does not give is proposed by you and shown
   at step 7. For any other missing fact, the first yes wins; an action
   of rules.md § 10 is never settled by this table:

   | Row | Question | Do |
   | --- | --- | --- |
   | 1 | Does the answer change which stories exist, or an acceptance criterion? | Before step 7: ask the person, one question at a time, or, from step 3 on, pick the answer that does less and show it at step 7 as a default. After step 7: when the answer changes a requirement or a decision, gates.md § After the yes; otherwise row 3. |
   | 2 | Can nobody answer now? | Write it under `## Open questions` with its owner. |
   | 3 | Otherwise | Pick the answer that does less (the smaller scope, the stricter limit) and name it in the report. |

3. **Name the capabilities and build the requirements.** Do layout.md
   § 2. Then build the requirement table in the three passes of
   rules.md § 2.
4. **Write the brief.** Create `<epic>`. Save the input, word for word,
   as `<epic>/briefing.md`. Write `<epic>/epic.md` from
   `templates/epic.md`, as rules.md § 1 says.
5. **Slice the epic into stories**, as rules.md § 6 says, and fill the
   `## Story map` table with status `draft`. When adding one story,
   first check that it is not under `## Out of scope`: if it is, stop
   and ask.
6. **Place the facts and write the documents.** First list, for each
   story of the map, the endpoints it calls, the events it sends or
   reads and the screens it shows or adds to: one that two stories name
   is a fact of rules.md § 3 row 6. Then put each data shape, table,
   permission, endpoint, event, screen and limit the stories name
   through rules.md § 3. Choose the documents with rules.md § 4, write
   each from its template as rules.md § 5 says, and fill `## Documents`.
   A decision that refers to something that already exists (a table, a
   column, a role, an endpoint) uses its real name: look it up in the
   project's docs, then in its schema or route files, and read the name
   and type only. A name found in neither is an open question.
7. **Get the yes.** Show the person, in one message: the outcome with
   its proof, the requirements still `proposed`, the documents chosen
   and left out, the decisions, any new constitution rule, the story
   map, and each default picked at step 2. Wait as rules.md § 10 says.
   Then:

   | The person | Do |
   | --- | --- |
   | says yes | Set the requirements and decisions to `accepted`. |
   | refuses a requirement | Set it to `declined` and add its bullet to `## Out of scope`. |
   | gives a rule of their own instead | Add an `own` row with `In briefing: answer` and their words in `Source`, and set the row it replaces to `declined`. |
   | refuses a decision, the story map or a constitution rule | Change it as they say and show that part again. |

   When an answer added or declined a requirement, run steps 5 and 6
   again for what it touches, and this step for what they add, before
   step 8.
8. **Epic gate.** Have gates.md § A judged, as its § Who judges and
   § Rounds say. A correction that adds something goes through
   gates.md § After the yes.
9. **Write and gate each story.** For each story that is `draft`,
   in any order (`Depends on` orders the build, not the writing): write
   `spec.md` from `templates/spec.md` as rules.md § 7 says, and
   `tasks.md` from `templates/tasks.md` as rules.md § 8 and
   build-plan.md §§ 1 and 2 say. Resolve a
   missing fact with the table of step 2; an open question goes in
   `epic.md`, and the story that needs it keeps `draft`. Then have gates.md § B judged
   for that story. A story that passes gets status `planned`, in its
   `spec.md` and in the story map. What the writing or a gate adds goes
   through gates.md § After the yes.
10. **Cut the waves and hand off.** When no story is `draft`, write
    or update `## Build waves` in `epic.md` as build-plan.md §§ 2 to 4
    say, then
    have gates.md § C judged; otherwise skip both and leave the
    statuses as they are. When it passes, set `epic.md` and each of its
    documents that is `draft` to `planned`, add or update the epic's
    rows in the indexes of layout.md § 6, and run the check once more:
    correct what it finds until it exits 0.
11. **Report**, as layout.md § 8 says.
