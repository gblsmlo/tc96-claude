# Gates

The three gates of the planning, the rows of each and how a verdict is
given. `<epic>` is defined in layout.md § 3; `<check>` is
`python3 <this skill's folder>/scripts/check_specs.py`.

## Who judges

A gate is judged by a reader that did not write the documents and is
told nothing about how they were written. The writer is whoever runs
the steps of SKILL.md. Under the `planning-lead`
agent, that reader is the `planning-gate` agent, started new for every
round. Anywhere else, the writer walks the rows and the judge is `self`.

The judge changes nothing and reads only:
- this file, rules.md, build-plan.md and layout.md;
- `<epic>`, and `docs/design-docs/constitution.md` when it exists;
- for gate A row 3, the folders and the catalog file layout.md § 2
  names.

## A. Epic gate

Run once the brief, the documents and the story map are written and the
person said yes, before any story spec; and again when § After the yes
says so.

| Row | Check | How | Passes when |
| --- | --- | --- | --- |
| 1 | Files and links | `<check> --epic-only <epic>` | exit 0 and `0 warnings` |
| 2 | Outcome | read `## Outcome` against rules.md § 1 row 1 | it names who, what and the proof |
| 3 | Capabilities | read `## Capabilities`; look for each key as layout.md § 2 says | every key is found or is marked `given by the person`, and exactly one is the owner |
| 4 | Market baseline | walk the facets of rules.md § 2 pass 1 for the owner capability | each facet has a requirement or a bullet in `## Out of scope` |
| 5 | Origin | compare each requirement with `briefing.md` | every row marked `In briefing: yes` is in the briefing; every row marked `answer` has the person's words in `Source` |
| 6 | Requirements | read each row | it is one line that can be false; none is `proposed`; every `declined` row has its bullet in `## Out of scope` |
| 7 | Placement | put each decision through rules.md § 3 | each sits in the document its row names, and a decision of `design.md` names two or more stories in `Used by:`, or is a contract with another capability |
| 8 | Documents | judge each row of rules.md § 4 against the requirements | every document whose condition holds is written; `## Documents` gives a reason for each `no` |
| 9 | Decisions | read each decision against its row of rules.md § 5; row 1 already checked that every label and table is there | what stands under each label is what the label names and can be checked; its status is `accepted` |
| 10 | Constitution | read each decision against each `C-<n>` | none breaks a rule, or the project has no constitution |
| 11 | Slicing | apply the bullets of rules.md § 6, and the signals of its table about the title and about `Depends on`, to the story map | no bullet is broken and neither signal matches |
| 12 | Decisions together | for each entity of `data-model.md`, follow each of its states through every decision that names the entity or its table: a constraint, an index, a policy, a limit, a migration step, an endpoint | no two decisions contradict, and no state is left where a constraint or a limit counts it wrongly (an expired row that still blocks an index, a revoked one that still takes a seat) |

## B. Story gate

Run once per story, when its `spec.md` and `tasks.md` are written.

| Row | Check | How | Passes when |
| --- | --- | --- | --- |
| 1 | Files and links | `<check> <epic>` | no finding and no warning names this story's folder |
| 2 | Criteria | read each `AC-<n>` against rules.md § 7 rows 2 to 4 | every row holds, for each criterion and for the set |
| 3 | Behaviour only | read `## Behavior` against rules.md § 7 row 1 | the row holds |
| 4 | Decisions cited | read each cited decision in its document | each exists, is `accepted`, and is cited as rules.md § 7 row 5 says |
| 5 | Missing citation | compare the spec with the epic's documents | nothing a document decides is contradicted, or written again beyond what rules.md § 7 row 5 allows |
| 6 | Sections | read the spec against rules.md § 7 rows 6 to 8 | every row holds |
| 7 | Size | apply the table of rules.md § 6 | no row matches |
| 8 | Open questions | read `## Open questions` | it holds only `None.` |
| 9 | Tasks | read `tasks.md` against rules.md § 8 and build-plan.md § 1 | every bullet holds, and the `Model:` line names, for each lane, the tier the table gives |

## C. Handoff gate

Run once, when no story is `draft`.

| Row | Check | How | Passes when |
| --- | --- | --- | --- |
| 1 | Files and links | `<check> <epic>` | exit 0 and `0 warnings` |
| 2 | Coverage | read the story map | every `accepted` requirement is covered by a story that is `planned`, `active` or `shipped` |
| 3 | Order | read `Depends on` of each story | at least one story depends on no other |
| 4 | Alone | read each `spec.md` | every decision, requirement and file it names exists in `<epic>`, and it never refers to `briefing.md` or to a conversation |
| 5 | Base | read `### W0 Base` against build-plan.md § 2 | it holds `None.` and no row of that section applies; or every contract of its row 1 and every missing piece of its row 3 has a base task, no story task writes a contract or a file of a base task, and every base task names its files and one command |
| 6 | Waves | list the `Write paths` of the stories of each wave, as build-plan.md § 3 says | no two stories of one wave share a file, no story is in a wave before a story it depends on, and no story could move to an earlier wave and still meet those two |

## Verdict

An optional first line that says the brief carried more than it should,
then one line per row, or one per failure when a row fails more than
once, then one verdict line. Nothing after it. Gate A row 9 is given
as one line per decision, gate A row 12 as one line per entity, and
gate B row 2 as one line per criterion, pass or fail, so that none is
skipped.

```
A 4 fail  epic.md:31  no requirement and no out-of-scope bullet for "failure and retry" of tenancy
A 5 pass
A 9 D-1 pass
A 9 D-2 fail  schema.md:14  `Constraints:` names no column
A 12 invite fail  schema.md:22  an `expired` invite still holds the unique index on (workspace, email) of D-3
gate A: fail (rows 4, 9, 12)
```

- A row is `pass`, `fail`, `not checked` or `not run`. A `fail` carries
  `file:line` and one sentence that says what is wrong, never how to
  fix it.
- A row is judged to its end: every decision, criterion or line that
  fails it gets its own `fail` line. Stopping at the first one costs
  the writer a round.
- `not checked` says what was missing. It counts as a fail.
- `not run` is only for row 1 when `python3` is missing or under 3.8.
  It does not count as a fail.
- The verdict line is `gate A: pass`, `gate B S-<n>: pass` or
  `gate C: pass`; or the same with `fail (rows <numbers>)`. When row 1
  was `not run`, it ends with `, script not run`.

## Rounds

- Before each round the writer runs the command of row 1 and corrects
  what it finds.
- After a `fail`, the writer corrects the files and asks for the whole
  gate again, from a new judge. A correction that completes the form
  of an `accepted` decision without changing what it decides needs no
  yes and is named in the report; one that changes what it decides is
  rules.md § 9.
- Rounds are counted per gate and, for gate B, per story. After three
  failed rounds of gate A or C, stop and give the person the last
  verdict. After three failed rounds of gate B, that story keeps
  `draft`, its last verdict goes in the report, and the other stories
  go on.
- Gate A run again for a requirement or a decision written after it
  passed (§ After the yes) counts its rounds from 1.
- The writer adds one row per round to `## Gate log` of `epic.md`: the
  date, the gate (`A`, `B S-<n>` or `C`), the round, the verdict line
  as it came, and the judge (`independent` or `self`).

## After the yes

A correction at SKILL.md step 8 or 9 can add something the person never
saw: a gate row or a writer's question asks for it.

| What appeared | Do |
| --- | --- |
| A story, split or added, that covers only `accepted` requirements | Add its row to the map and write it at SKILL.md step 9. No yes and no new gate A: the check and gate B cover it. |
| A requirement, or a decision no document holds | The four orders below. |
| A change to an `accepted` decision (a writer's question, a gate B row, a contradiction gate A row 12 missed) | rules.md § 9. Its yes is asked with the four orders below, at their order 2; until it comes, the stories that cite the decision keep `draft`. Never pick the change as a default. |

| Order | Do |
| --- | --- |
| 1 | Write it as `proposed`: the requirement as rules.md § 2 pass 3 says, the decision in the document rules.md § 3 names. Add the requirement to `Covers`, or cite the decision, in each story that needs it; a `planned` one goes back to `draft`. A document that is new gets `yes` in `## Documents`. Stop gating those stories; before gate A has passed, that is the whole epic. Go on with the rest. |
| 2 | When nothing else can go on, give the text of rules.md § 10 row 1 or 2 for every waiting item, in one message, and wait. Without a yes in this run, what waits keeps `draft` and the item goes in the report as waiting. |
| 3 | On the yes, set it `accepted`, run SKILL.md steps 5 and 6 for a new requirement, and run step 8 again. |
| 4 | When gate A passes, gate the stories of order 1. |

Gates B run at the same time can find an item that touches a story
another judge is reading. A `pass` that comes back for a story order 1
now touches is not used: the story keeps `draft`, the verdict is logged
with `, set aside` after it, and the story is gated again at order 4.
