# Build plan

How the plan is cut so that several agents build at the same time
without reading or writing each other's files. A plan is judged by how
fast it can be built, as much as by what it covers. `<epic>` is defined
in layout.md § 3.

## 1. The `Model:` line

The line names one tier for each lane that has a task, and what in the
story matched the row:
`Model: backend opus · high, because it serves D-7 of rls-policies.md; client sonnet · medium, because it is a screen over the base's contract`.
For each lane, the first yes wins:

| Row | Do the lane's tasks | Tier |
| --- | --- | --- |
| 1 | serve a decision of `rls-policies.md` or `migration.md`, change sign-in or who may do what, remove data, or use something of a capability other than the owner that no `accepted` decision names | `opus · high` |
| 2 | only change text, configuration or a file filled from decided content | `haiku · low` |
| 3 | anything else: a screen or a client action over a contract of the base, a proof | `sonnet · medium` |

## 2. The base

The base is the contract of the whole epic and what two or more stories
write. It is built once, before any story, by the tasks `B-<n>`.

| Row | Goes in the base | Example |
| --- | --- | --- |
| 1 | The contract (input, answer, refusals) of every endpoint, event and job the epic adds: those `design.md` decides and those under `## Own interfaces` of each story. One story's contract goes here too: its screen and its proofs start from it without waiting for the route. | `B-1: write the contract of the five invite routes` |
| 2 | A helper, a rule or a mount point (an exports file, a router, a registry) that two stories with no `Depends on` path between them write. | `B-3: take the seat count out of the send use-case` |
| 3 | A piece the proofs of a `## Verification` need and the project lacks: a service, a seed, a worker in the browser suite. | `B-4: start the worker with the browser suite` |

- No story task writes a contract or a file of a base task.
- To find row 2, list the `Write paths` of every `tasks.md`. Stories in
  one `Depends on` chain may write the same file, one after the other.
- To find row 3, read each `## Verification` and look for the command
  and the services of each kind of proof in the project's test
  configuration. A piece not found there is a base task.
- A base task is one row of
  `ID | Task | Role · model | Write paths | Waits for | Done when`. Each
  column but the third is written as rules.md § 8 says for a story
  task. `Role · model` names who writes it and the tier: `architect ·
  opus · high` for a contract; for rows 2 and 3, the lane of rules.md
  § 8 that writes it (`backend`, `client`, `UI kit` or `proofs`), with
  the tier of the row of § 1 the task matches.
- A base with no task (the epic adds no endpoint, event or job, and
  rows 2 and 3 find nothing) holds `None.` under `### W0 Base`, and the
  table of waves has no `W0` row.

## 3. Waves

A wave is the set of stories built at the same time. `W0` is the base.

- Two stories share a wave only when neither depends on the other,
  directly or through other stories, and they share no file. Two
  `Write paths` share a file when one file could match both; when that
  cannot be told, they share it.
- Put each story in the first wave after the waves of the stories it
  depends on. When the section is first written, a story that is
  already `active` or `shipped` is in no wave.

For each two stories of a wave that share a file, the first yes wins.
After a row changes something, check the wave again.

| Row | Question | Do |
| --- | --- | --- |
| 1 | Do both only add to the file (an exports file, a router)? | Move that part to the base (§ 2 row 2) and take the file out of both tasks. |
| 2 | Can each write a file of its own (one file per use-case, one per route group)? | Change the `Write paths` of both, each new file with `(new)`. |
| 3 | Otherwise | Move the story with the higher ID to the next wave, and after it each story that depends on it. |

- A change this section makes to a `tasks.md` touches only
  `Write paths` and `Waits for`: it removes no task and no criterion.
  It needs no new gate B; run the check again after it.
- When the section already exists (a story was added), a wave with a
  story that is `active` or `shipped` keeps its row and its number, and
  no wave is renumbered. Place only the stories that are `draft` or
  `planned`, in the waves after it. A new base task gets the next
  `B-<n>`, is added under `### W0 Base`, and has a wave row of its own
  before the new story's wave, with the `B-<n>` under `Runs`. A file an
  `active` story writes counts as shared: the new story goes in a later
  wave.

## 4. `## Build waves` in `epic.md`

Written at SKILL.md step 10, after `## Story map`:

```
## Build waves

| Wave | Runs | Starts from | Closes when |
| --- | --- | --- | --- |
| W0 | B-1, then B-2 ‖ B-3 | the default branch | every `Done when` of the base holds |
| W1 | S-1 ‖ S-3 | W0 merged | every story of the wave is merged |

### W0 Base

| ID | Task | Role · model | Write paths | Waits for | Done when |
| --- | --- | --- | --- | --- | --- |
```

- `Runs`: `‖` joins what runs at the same time; `then` joins what runs
  in order, as `Waits for` says.
- `Starts from`: `the default branch` for `W0`, and `W<n-1> merged` for
  every other wave, unless the person named a branch.
