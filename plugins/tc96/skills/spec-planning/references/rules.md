# Rules

How each planning document is written. The folders, IDs and statuses
named here are defined in layout.md §§ 3-5.

## 1. The epic brief

| Row | Rule | Example |
| --- | --- | --- |
| 1 | The outcome says who can do what once the epic is done, and what is observed to prove it. Never a list of features. | `An admin adds colleagues to the workspace without opening a ticket. Proven by invites accepted per week.` |
| 2 | `## Out of scope` has at least one bullet, each something a reader could expect from the title. Every `declined` requirement has one. | `Invite by public link.` |
| 3 | The brief holds only what two or more stories need, and stays under 150 lines. | The text of the invite e-mail goes in the story that sends it. |

## 2. Requirements: the market first

A requirement is one thing the epic must do, in one line that can be
false. The `## Requirements` table of `epic.md` holds them all: every
`market` row first, then every `own` row.

| Origin | Is | The `Source` column holds |
| --- | --- | --- |
| `market` | what a product with this capability is expected to do, whatever the product | the standard by name and section (`RFC 6749 § 4.1`, `OWASP ASVS V3`), or `common practice` when no standard can be named with certainty. Never an invented citation. |
| `own` | a business rule or a specification particular to this product | the briefing's words; or, for a row marked `In briefing: answer`, the person's words |

Build the table in three passes, in order.

1. **The market baseline.** For the owner capability, walk these
   facets and write what a product with that capability is expected to
   do, one `market` row each. A reached capability gets no walk: write
   only what the epic needs from it.
   the life of the main entity (create, read, change, remove, expire) ·
   who may do each action · limits and abuse (duplicates, rate,
   guessing) · failure and retry · what the people involved are told ·
   the record kept · isolation between tenants and users · the states of
   a screen (empty, loading, error), when there is one.
   `A task manager with invites` gives: invite by e-mail, a single-use
   token that expires, send again, revoke, the role chosen at invite,
   accept with an existing or a new account, a list of pending invites,
   a second invite to the same e-mail refused, no hint on whether the
   e-mail has an account.
2. **The briefing.** For each thing the briefing asks: when it matches a
   baseline row, set that row to `In briefing: yes` and `accepted`. When
   it is particular to the product, write an `own` row, `accepted`. When
   it replaces a baseline row, set that row to `declined` and write
   `replaces R-<n>` in the own row's `Source`.
3. **What the briefing does not mention.** Every baseline row left with
   `In briefing: no` is a suggestion: status `proposed`, put to the
   person at SKILL.md step 7. A row that is not in the briefing is
   always `market`; never write an `own` row nobody stated.

## 3. Where a fact lives

Put each fact the stories need through this table. The first yes wins.

| Row | Is the fact | It lives in |
| --- | --- | --- |
| 1 | a rule every future epic must obey | `docs/design-docs/constitution.md` |
| 2 | an entity, a field, a relation, a state, or which capability writes it | `data-model.md` |
| 3 | a table, a column, a type, an index or a constraint | `schema.md` |
| 4 | who may read or write a row | `rls-policies.md` |
| 5 | how existing data or structure changes | `migration.md` |
| 6 | needed by two or more stories: an endpoint, an event, a screen, a flow, a limit, a library | `design.md` |
| 7 | needed by one story only | that story's `spec.md`. It is not a decision. |

## 4. Which documents an epic gets

`briefing.md`, `epic.md` and, per story, `spec.md` and `tasks.md` are
always written. Each row below is judged on its own.

| Document | Written when |
| --- | --- |
| `data-model.md` | the epic adds or changes an entity, a relation or a state |
| `schema.md` | `data-model.md` changes what is stored |
| `rls-policies.md` | a table of `schema.md` holds rows owned by a tenant or a user, or the epic changes who may read or write |
| `migration.md` | `schema.md` changes a table that already exists, or removes or renames anything |
| `design.md` | § 3 row 6 placed a fact, or the epic reaches another capability |
| `constitution.md` | § 3 row 1 placed a fact |

The `## Documents` table of `epic.md` has one row for each of the first
five, with `yes` or `no` and the reason in one line.

## 5. The documents and their decisions

- A decision is a heading `### D-<n> <title>`, then the line
  `Status: proposed`, in the document § 3 names, written from that
  document's template. It holds the labelled lines and the table of
  its row below, each with something that can be checked or `None.`,
  and ends with `Rejected: <the alternative and why>`. The check
  refuses a decision that lacks one (`SP-17`).
- One decision per entity, table, guarded thing, change or shared
  thing. A `design.md` with more decisions than the epic has stories
  has probably taken facts one story needs (§ 3 row 7): place them
  again.
- In something that already exists, a decision holds only what the
  epic adds or changes.
- A decision written after the person's yes goes through gates.md
  § After the yes.
- A document stays under 150 lines.

| Document | One decision is | It holds | Example |
| --- | --- | --- | --- |
| `data-model.md` | one entity | a table `Field`, `Type`, `Required`; `Relations:`; `States:` with each move between them; `Written by:` the capability | `States: pending -> accepted, pending -> revoked` |
| `schema.md` | one table, by its name in the database | a table `Column`, `Type`, `Null`; `Keys:`; `Indexes:`; `Constraints:` | `Constraints: unique (workspace_id, email) where status = 'pending'` |
| `rls-policies.md` | one guarded thing: a table, a function or a grant | `Guards:` its name; a table `Action`, `Who`, `Condition`; `Test:` the check that shows a second tenant is refused | `select`, `members`, `the row's workspace is theirs` |
| `migration.md` | one change to what exists | `Steps:` numbered, each ending `(reversible)` or `(one-way)`, and `deletes data` when it removes data (§ 10 row 6); `Backfill:`; `Lock:`; `Rollback:` | `2. Backfill invite.role with 'member' (reversible)` |
| `design.md` | one thing two or more stories share, or one thing the epic needs from another capability | `Kind:` `endpoint`, `event`, `limit`, `screen`, `flow` or `other`; then, by kind: the method and path or the name, the input, the output and each error with its status; the number with its unit; where the screen is reached from and its states; for `other`, its name, its fields or values and who provides it; `Used by:` the stories. An endpoint only one story calls is not here (§ 3 row 7). | `POST /invites -> 201, 409 duplicate, 422 invalid e-mail` |
| `constitution.md` | no decision heading: one line per rule | `C-<n>: <rule that a test, a lint rule or a review can check>` | `C-3: every table with tenant rows has a row-level policy.` |

## 6. Slicing the epic into stories

- A story delivers something a person can observe on its own, and fits
  one delivery: one pull request, accepted in one review.
- Slice by behaviour, never by layer. `Send an invite`, `Accept an
  invite`; not `Database`, `API`, `UI`.
- `Covers` names the requirements the story delivers, `proposed` ones
  included until the person answers. Every `accepted` requirement is
  covered by at least one story; a `declined` one by none.
- `Depends on` names the stories that must ship first. No cycle.

A story that matches a row is too large or badly cut:

| Signal | Do |
| --- | --- |
| More than 7 acceptance criteria; or more than 10, when one action and its screen fill the story alone | Split by the action the criteria describe. A screen and an endpoint that only it calls stay in one story; a screen may be its own story only over endpoints a decision of `design.md` already holds. |
| The title needs "and" | One story per verb. |
| The criteria describe two kinds of user | One story per kind. |
| It depends on more than two stories | Slice again, then run SKILL.md step 6 again: a decision is probably missing. |

## 7. The story spec

| Row | Rule | Example |
| --- | --- | --- |
| 1 | `## Behavior` says what the system does, seen from outside. No class, file or library name, unless a cited decision names it. | `The admin enters an e-mail and the person receives a link.` |
| 2 | An acceptance criterion is one line that can fail: `AC-<n>: Given <state>, when <action>, then <observable result>.` The three words are written in the document's language. | `AC-2: Given a pending invite, when the same e-mail is invited again, then no second e-mail is sent and the response is 409.` |
| 3 | A criterion names a value, never an adjective. | `within 300 ms`, not `fast`. |
| 4 | A criterion covers one behaviour: one action and one kind of result. Values that only move the state across a limit, or that pick among the codes of one refusal, are listed in that one criterion, each with its result. The set covers the happy path, each expected error, both sides of each limit, and every requirement in `Covers`. | `AC-3: Given an invite sent 71 hours ago, then 73 hours ago, when it is accepted, then the first joins and the second answers 404.` |
| 5 | A decision is cited by ID with one line on how the story uses it. Its table, field list, payload or policy is never written again. Single values of it (a number with its unit, a status code, a name) may be written in `## Behavior` or in a criterion, with or without the ID. | `D-2: the request body of the send endpoint.` · `at most 20 invites per hour` |
| 6 | `## Own interfaces` holds only what § 3 row 7 placed there. | |
| 7 | `## Out of scope` has at least one bullet. | `Sending the invite again.` |
| 8 | `## Verification` names, for every criterion, how it is checked: an automated test, a manual step, a metric. | `AC-1 to AC-3: integration test. AC-4: manual, in staging.` |

## 8. tasks.md

- One row per task: a verb first, the criteria it serves, its lane
  (`backend`, `client`, `UI kit` or `proofs`), the files it writes, the
  tasks it waits for, and one scoped command with the result it shows.
  `| T-2 | Refuse a second pending invite | AC-2 | backend | src/invites/send.ts | T-1 | bun test test/send.test.ts: the request answers 409 |`
- A task is the work of one agent in one lane: steps on the same files,
  in one transaction or one component, are one task. Every criterion is
  served by a task. At most 10 tasks; more sends the story back to § 6.
- `Write paths` are files or globs of the project, never a package; a
  new one ends with `(new)`. No story task writes a contract (build-plan.md § 2).
- `Waits for` names only a task whose output this one reads or whose
  file it writes. A screen does not wait for its route, nor a proof for
  the code: the contract gives them the shape.
- The line `Reads:` names the only documents and sections a builder
  needs; the line `Model:` is build-plan.md § 1.

## 9. Changing a decision

No story spec changes a decision. A change follows these steps, in order.

1. **Find the stories that cite it**: `grep -rlw "D-<n>" <epic>/stories`,
   and read the status of each.
2. **Get the yes.** A request from the person that states the new
   content is the yes. When you, a writer or a judge found the problem,
   write the new content under the decision as `Change proposed:`, give
   the text of § 10 row 4 as gates.md § After the yes says, and gate no
   story that cites the decision until the person answers.
3. **Pick the way.** The yes of step 2 covers the new decision.

   | Case | Do |
   | --- | --- |
   | The decision is `proposed`, or no story that cites it is `active` or `shipped` | Edit the decision in place. |
   | A story that cites it is `active` or `shipped` | Write a new decision `D-<m>` with status `accepted` in the same document. Set the old one to `superseded by D-<m>`. |

4. **Revise the `draft` and `planned` stories** that cite it: cite the
   new ID when there is one, correct the criteria and `tasks.md`, set
   the story to `draft`, and run SKILL.md step 9 on it.
5. **Leave the `active` and `shipped` stories as they are.** Give the
   text of § 10 row 5 for each.

## 10. What needs the person's yes

Never do the action without a yes, and never default one. Until then,
give the text in the report. At SKILL.md step 7, rows 1, 2, 3 and 8 are
asked in one message that lists the items; the texts below are for a
row asked alone.

| Row | Action | Text for the report |
| --- | --- | --- |
| 1 | Set a `proposed` requirement to `accepted` | `R-<n> is not in the briefing. I suggest the market standard: <requirement> (<source>). Say yes, or tell me your own rule.` |
| 2 | Set a decision to `accepted` | `D-<n> is proposed in <document>. Say yes to accept it.` |
| 3 | Write the story specs. A request to add one named story is the yes for that story; a story of gates.md § After the yes row 1 needs none. | `The story map is in <epic>/epic.md. Say yes and I write the specs.` |
| 4 | Change a decision that is `accepted` | `D-<n> needs to change: <what>. It affects <stories>. Say yes and I change it and revise them.` |
| 5 | Write a new story because one that is `active` or `shipped` no longer matches a decision | `S-<n> was built on D-<n>, now superseded. Say yes and I add a story that brings it to D-<m>.` |
| 6 | Accept a migration step marked `deletes data` | `Step <k> of migration.md deletes <what>. Say yes to keep it in the plan.` |
| 7 | Plan in a capability that has no docs folder | `<c> has no folder under docs/capabilities/. Run tc96-claude docs --capability=<c>, or tell me another key.` |
| 8 | Write a rule in `constitution.md` | `C-<n> would bind every future epic: <rule>. Say yes to add it.` |
