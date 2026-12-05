# Contract

From the current state to a closed contract: every item the issue asks for has what exists today, a delivery and a checkable "done when", and every decision is in the person's words.

## 1. The contract

Write `<run>/contract.md` from `issue.md` and `current-state.md`, one row per item the issue asks for:

| # | Asked (verbatim from the issue) | Exists today | Delivery | Done when | Status |
| --- | --- | --- | --- | --- | --- |

`Exists today` comes from `current-state.md`'s `## Asked × exists`, with its source; "nothing" carries the search that found nothing. `Status` is `decided` (the question as it was asked, the person's words, and where they wrote them), `proposed` (by the factory, waiting confirmation) or `open` (a question). An answer such as "Ok" or "Sim, os dois" means nothing to a fresh agent without the question it answers, so the question is always copied next to it. Out of scope goes in a list below the table, each item with where it goes instead.

Technical debt is never a row (`FAC-17`). Each item of `## Debt → decisions` is one question of the first round, with the options: keep it, open a separate issue, or include it in this delivery. Only an answer that includes it, in the person's words, adds a row, with that answer as its decision.

Below the table, `## Document`: the document this delivery needs beside the plan and the tasks, one of `spec` (the technical design), `feature`, `story`, or `tasks` only. It is one question of the first round, decided by product and architecture, with the factory's recommendation: a `spec` when the delivery changes a contract or crosses workspaces; a `story` when it is one flow a person walks; a `feature` when the issue does not yet state the slice's benefit and its "done when"; `tasks` only for a change inside one area with no new rule and no new contract.

## 2. The card loop

1. Post one comment, signed on its first line `**[tc96:eng-delivery · Contract · round N]**`, with the contract and the numbered questions: the `open` rows, the document, the debt decisions and the questions of `current-state.md`'s `## Open`. Each question names its decider (product, architecture) and the factory's recommendation, labeled as a recommendation.
2. End the turn. The factory waits for the person.
3. When the person says they answered, read only the comments after the last signed one that do not carry the signature. An answer given in the chat is copied to the card, signed, with the person's words quoted.
4. An answer becomes `decided` with its quote. An answer that leaves a choice between two readings is asked again, as one question (`FAC-05`). A proposal the person did not confirm in words stays `proposed`.
5. An answer that changes what exists (the person says the code does something else) is a claim: send it to `factory-challenger` before the row changes. An answer that reaches an area no search read goes back to Search for that area (`search.md` step 2) before the row is decided.
6. Each answer to a question of `current-state.md`'s `## Open` is written under that question, with the person's quote, so the plan reads the answer beside the fact.
7. Repeat until the contract closes.

## 3. Closing

The contract closes when every row has a delivery and a checkable "done when", every row is `decided`, the document is decided, every question of `## Open` and every debt decision is answered, and no row rests on an `unproven` claim. Then:

1. Rewrite the issue body: `## Pedido original` with the original text verbatim, then `## Scope`, `## Done when`, `## Decisions` (each with its source), `## Out of scope`, `## Evidence` (empty), `## Parent`. Use `--no-start` on Multica.
2. Set the board fields through `board-multica` or `board-gh`: one capability (`BMC-11`, `BGH-10`), the domain of the manifest as `current-state.md`'s structure confirms it, a new capability only by the person's words (`ARCH-03`), the level and the discipline where the board defines them. Report what the board cannot hold.
3. Create the issues for what went out of scope, and for the debt the person sent to a separate issue, when the person asked for them.
4. Go to Docs.
