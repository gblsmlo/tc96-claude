---
name: test-fundamentals
description: Use before writing a test, when what to test and at which level has to be decided — "which level should this test be", "unit, integration or e2e", "should this be an E2E test", "which cases does this rule need", "what are the boundary values", "derive the test cases from this criterion", "is this set of tests enough". Turns each rule into a sentence that can be false, picks the lowest level that can prove it (unit, integration, browser) and derives the cases with a named technique — boundary values, equivalence classes with the invalid ones, decision table, state transition with the invalid transitions, use case, pairwise — then checks that breaking the code turns a case red, citing `TD-*` IDs. Returns a case table: rule, level and why, technique, cases. Not for writing the test (bun-test-build, playwright-build, storybook-write), organizing or auditing a managed set of cases (test-management), or reviewing an existing suite (bun-test-review, playwright-review).
tags:
  - skill
  - testing
  - test-fundamentals
---

# test-fundamentals

Decides **what** to test and **at which level**, before anyone writes a test. The writing skills start from its output.

## When to use

| Situation | Go to |
| --- | --- |
| a rule, a criterion or a function needs its cases and its level | this skill |
| writing the `bun test` file | `bun-test-build`, after this one |
| writing the browser journey | `playwright-build`, after this one |
| a story's interaction test | `storybook-write`, after this one |
| organizing cases as area → feature → scenario, or a coverage matrix | `test-management` |
| a flaky, slow or loose suite that already exists | `bun-test-review`, `playwright-review` |

## Process

1. **The rule as a sentence that can be false.** One rule per sentence: "a quantity outside 1 to 10 is refused". A sentence with "and" is two rules (`TD-01`).
2. **The level** by the tree below, with the reason written next to the rule (`TD-02`).
3. **The technique** by the shape of the rule, from the table below; a rule may need two (`TD-04` to `TD-09`).
4. **The cases**: each with its input, its expected result and why it exists (which class, which boundary, which transition). The expected result comes from the rule, never from what the code returns today (`TD-10`).
5. **Proof that it can fail**: for each case, name the change to the code that would turn it red (swap `<` for `<=`, drop a condition, return `null`). A case no change can turn red proves nothing (`TD-11`).

## The level

Pick the lowest level that can prove the rule; technique and level are independent choices.

| The rule needs | Level |
| --- | --- |
| a pure decision: a calculation, a validation, a mapping, with no I/O | `unit` |
| data: a query, a transaction, a constraint, another tenant's rows | `integration`, against a fresh database |
| a route: its status, its body, its refusal, its access check | `integration`, through the server's own handler (`app.handle` in Elysia), no network |
| real focus or keyboard, navigation between pages, or the chain browser → app server → api with a signed-in session | `browser` (`*.e2e.ts`) |

- A test that mocks the framework's own runtime or request context does not prove a `browser` rule at a lower level; it proves the mock (`TD-03`).
- A rule that fits a lower level does not go to the browser because it is visible on a screen. The answer to "should this be E2E?" is usually no.

## The technique

| The rule's shape | Technique | Cases |
| --- | --- | --- |
| a range or a size limit | boundary values (`TD-04`) | just below the minimum, the minimum, the maximum, just above the maximum |
| inputs the system should treat alike in groups | equivalence classes (`TD-05`) | one per valid class and one per **invalid** class |
| a collection, a string, an optional field, a date | non-numeric boundaries (`TD-06`) | see the table below |
| an output that depends on a combination of conditions | decision table (`TD-07`) | one row per distinct outcome; a combination the rule does not answer is a gap |
| behavior that depends on the state before | state transition (`TD-08`) | every valid transition and the **invalid** ones: approve a draft, send twice |
| a flow an actor walks | use case | the main flow, each alternative, each exception |
| many independent parameters | pairwise or risk (`TD-09`) | every pair of values, or the combinations ranked by risk, never an arbitrary handful |
| a known failure of this kind of system | error guessing | the failure, and the check that would have caught it added to the checklist |

Non-numeric boundaries:

| Boundary | Cases |
| --- | --- |
| collection | empty, one element, many, the maximum allowed |
| string | empty, one character, the maximum length, above it |
| text | leading or trailing space, accents, emoji, right-to-left |
| optional | absent, `null`, present and empty |
| date | end of month, leap year, time zone change, daylight saving |
| number | zero, negative, floating-point precision |

## Rules

| ID | Rule |
| --- | --- |
| `TD-01` | One rule, one sentence that can be false. A sentence with "and" or "or" is split. |
| `TD-02` | The level is the lowest that can prove the rule, and its reason is written next to it. |
| `TD-03` | A mock of the framework's runtime or request context never stands in for the browser. |
| `TD-04` | An input with a range or a size limit gets boundary values; the happy path alone is never enough. |
| `TD-05` | Equivalence classes cover the invalid classes, not only the valid ones. |
| `TD-06` | A collection has a case for empty, one element and the maximum allowed. |
| `TD-07` | A combination of conditions gets a decision table; a combination the rule does not answer is a gap for whoever owns the rule, never a guess. |
| `TD-08` | A state machine has a case for an invalid transition, not only the valid ones. |
| `TD-09` | Many independent parameters are reduced by an explicit criterion (pairwise or risk), never by picking a few combinations. |
| `TD-10` | The expected result comes from the rule. A case written from what the code returns today proves the current behavior, not the rule. |
| `TD-11` | Before a set of cases is called enough, name, for each case, the change to the code that turns it red. Coverage finds what is not tested; it is never the target. |
| `TD-12` | High cyclomatic complexity is a reason to split the function before testing it, not a count of cases to write. |

## Output

| Rule | Level and why | Technique | Cases (input → expected, why) | Turns red when |
| --- | --- | --- | --- | --- |

Then **Gaps**: each combination or class the rule does not answer, and who decides it.

## Self-check

- [ ] Every rule is one sentence that can be false.
- [ ] Every rule has a level and the reason for it; no rule is in the browser only because it is visible.
- [ ] Every range has its four boundary values; every collection has empty, one and the maximum.
- [ ] Every set of classes has its invalid classes; every state machine has an invalid transition.
- [ ] Every expected result comes from the rule.
- [ ] Every case names the change that turns it red.
- [ ] Every unanswered combination is a gap with its decider.

## References

- [Teste de Software — Técnicas de Design de Caso](../../referencias/teste-de-software-tecnicas-de-design-de-caso.md): the techniques with worked examples, coverage, mutation testing and the anti-patterns (`TS-TEC-01` to `TS-TEC-09`, which `TD-04` to `TD-12` follow).
