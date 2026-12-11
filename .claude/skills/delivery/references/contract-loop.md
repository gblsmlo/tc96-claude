# Contract

From the current state to a contract the agents can plan from: every item the issue asks for has what exists today, a delivery, a checkable "done when" and a status by the decision policy. The person is asked only the blocking questions, once, at stop 1, at the end of the Plan stage, where they approve the contract and `acceptance.md`; the plan, the document and the tasks are written after it, in the Builder.

## 1. The contract

Write `<run>/contract.md` from `issue.md` and `plan/current-state.md`, one row per item the issue asks for:

| # | Asked (verbatim from the issue) | Exists today | Delivery | Done when | Status | Rule or quote |
| --- | --- | --- | --- | --- | --- | --- |

`Exists today` comes from `current-state.md`'s `## Asked × exists`, with its source; "nothing" carries the search that found nothing. `Status` is one of:

- `decided-by-policy`: the factory decided it; `Rule or quote` names the rule of the decision policy below.
- `blocking`: a question for the person at stop 1; the row also carries the factory's recommendation, labeled as a recommendation.
- `decided`: the person's words, with the question as it was asked and where they wrote it. An answer such as "Ok" or "Sim, os dois" means nothing to a fresh agent without the question it answers, so the question is always copied next to it.

Out of scope goes in a list below the table, each item with where it goes instead.

Below the table, `## Document`: the document this delivery needs beside the plan and the tasks, decided by policy (rule `POL-DOC`). `doc-writer` writes only a `story` or a `feature`; a spec is never a separate document:

| The delivery | Document |
| --- | --- |
| changes a contract or crosses workspaces | none: the architect's `plan.md` is the spec |
| is one flow a person walks | `story` |
| the issue does not yet state the slice's benefit and its "done when" | `feature` |
| a change inside one area with no new rule and no new contract | `tasks` only |

Then write `<run>/acceptance.md` from `contract.md`: one row per contract row with `#`, `Asked` (verbatim), `Done when` and `Decision` (the rule of the policy, or the question and the person's words). Leave out `Exists today`, every `file:line` and everything from `plan/current-state.md` (`FAC-12`). It is the contract between the Plan and the Builder: it is approved with the contract, the Builder never edits it, and a divergence that touches it goes back to the person. When an answer changes a contract row, the same row changes here.

## 2. The decision policy

The agents decide by the issue, `current-state.md` and the plan; the person decides what only a person can. Apply the first rule that matches.

| ID | The point | Decided by | How |
| --- | --- | --- | --- |
| `POL-BLK` | an asked item with two readings that change what the user sees or does; a new capability (`ARCH-03`) or a second repository or domain; a row that changes who may do what or which data is kept or removed in `auth`, `rbac`, `tenancy`, `billing` or `data`; a destructive migration or a data deletion; a breaking change to a contract consumed outside this delivery; a version change (a package's `version`, an existing dependency's version, the runtime or toolchain version); an `unproven` claim a row's scope rests on; a debt item that blocks a row | the person: `blocking` | one question with the factory's recommendation, answered at stop 1 before the Builder plans |
| `POL-READ` | an asked item with one reading | factory | the delivery and "done when" as the issue states them, made checkable |
| `POL-DOC` | the document of the delivery | factory | the table under `## Document` |
| `POL-DEBT` | a debt item that blocks no row | factory | out of the delivery; listed at stop 1 as a proposed separate issue, created only on the person's words (`FAC-17`) |
| `POL-OPEN` | a question of `current-state.md`'s `## Open` that changes no row's scope | factory | the reading the evidence supports, written as a premise with its risk in `plan.md`'s open items |
| `POL-UNPROVEN` | an `unproven` claim that changes no row's scope | factory | a premise with its risk, never a fact |
| `POL-FAILS` | a `fails` or `differs` on a behavior the issue's items touch, which no row asks to change | factory | out of scope, listed at stop 1 as a proposed bug for the bug workflow |
| `POL-TECH` | placement, layers, public surface, contract shape, indicators, tradeoffs | `architect` | the plan |
| `POL-SCOPE` | something the issue does not ask for | factory | out of scope, with where it goes |

A point that fits no rule is `blocking`. When an answer of the person conflicts with a `decided-by-policy` row, the answer wins and the row becomes `decided`.

## 3. Stop 1: the sheet

Stop 1 comes right after the contract and `acceptance.md`, at the end of the Plan stage:

1. Post one comment on the card, signed on its first line `**[tc96:delivery · Stop 1]**`, with: the contract table; the `blocking` questions, numbered, each with its decider (product, architecture) and the factory's recommendation; the `decided-by-policy` rows in one list with their rules; the debt and the bugs proposed as separate issues; a `new` test-plan area of the manifest; and `acceptance.md`, since `.specs/` never reaches the board.
2. Write the same sheet in the chat, and end the turn. The factory waits for the person.
3. The person answers in the chat or on the card. Read only the card comments after the last signed one that do not carry the signature; copy an answer given in the chat to the card, signed, with the person's words quoted.
4. An answer becomes `decided` with its quote. An answer that leaves a choice between two readings is asked again, as one question. An answer that changes what exists (the person says the code does something else) is a claim: send it to `delivery-plan` before the row changes. An answer that reaches an area no search read goes back to Search for that area (`search.md` step 2).
5. An answer that differs from the recommendation changes the rows it touches in `contract.md` and `acceptance.md`: challenge the changed claims with `delivery-plan`, and post the changes signed `**[tc96:delivery · Stop 1 · changes]**`. Ask again only when the change created a new `blocking` point.
6. Approval is the person's words approving the sheet, or the issue moved to `todo` by them: the run log shows every status the factory set, and the factory never sets `todo` (`FAC-04`). An answer to the blocking questions alone is not an approval.

## 4. After approval

1. Write `**Approved**: <date> - user: "<their words>"` in `contract.md` and `acceptance.md`.
2. Rewrite the issue body: `## Pedido original` with the original text verbatim, then `## Scope`, `## Done when`, `## Decisions` (each with its rule or its quote and source), `## Out of scope`, `## Evidence` (empty), `## Parent`. Use `--no-start` on Multica. The story and its criteria are added later by the Builder (`delivery.md`, `## Builder`).
3. Set the board fields through `board-multica` or `board-gh`: one capability (`BMC-11`, `BGH-10`), the domain of the manifest as `plan/current-state.md`'s structure confirms it, a new capability only by the person's words (`ARCH-03`), the level and the discipline where the board defines them. Report what the board cannot hold.
4. Create the issues for what went out of scope, the debt and the bugs the person asked for.
5. Go to the Builder (`delivery.md`, `## Builder`).
