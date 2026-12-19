---
name: test-design
description: "Decides what to test and at which level before a test exists: rules as sentences that can be false, the lowest level, cases by named technique (TD-*). Not for writing tests (bun-test-build, playwright-build)."
tags:
  - skill
  - testing
  - test-design
docs:
  - ../../referencias/teste-de-software-tecnicas-de-design-de-caso.md
---

# test-design

Decide what to test and at which level, before anyone writes a test. Turn each rule into a sentence that can be false, pick the lowest level that can prove it (unit, integration, browser), derive the cases with a named technique (boundary values, equivalence classes with the invalid ones, decision table, state transition with the invalid transitions, use case, pairwise), check that breaking the code turns a case red, and return a case table. The writing skills start from that output.

## References

| File | Holds | Read at |
| --- | --- | --- |
| [Teste de Software - Técnicas de Design de Caso](../../referencias/teste-de-software-tecnicas-de-design-de-caso.md) | the techniques with worked examples, coverage, mutation testing and the anti-patterns (`TS-TEC-01` to `TS-TEC-09`, which `TD-04` to `TD-12` follow) | step 3, for a technique not worked here |

## When this skill stops or hands over

| Case | Do |
| --- | --- |
| A rule, a criterion or a function needs its cases and its level | This skill. |
| A question only ("should this be an E2E test?") | Answer from § The level, with the `TD-*` ID. Write nothing. |
| Writing the `bun test` file | `bun-test-build`, after this skill. |
| Writing the browser journey | `playwright-build`, after this skill. |
| Organizing cases as area → feature → scenario, or a coverage matrix | `test-management`. |
| A flaky, slow or loose suite that already exists | `bun-test-review`, `playwright-review`. |

## Steps

1. **State the rule.** One sentence that can be false per rule (`TD-01`).
2. **Pick the level** from § The level, and write the reason next to the rule (`TD-02`, `TD-03`).
3. **Pick the technique** from § The technique by the shape of the rule; a rule may need two (`TD-04` to `TD-09`).
4. **Write the cases.** Each has its input, its expected result and why it exists (which class, boundary or transition). The expected result comes from the rule (`TD-10`).
5. **Prove it can fail.** For each case name the change that turns it red: swap `<` for `<=`, drop a condition, return `null` (`TD-11`).
6. **Check and report** with the table of § Output and the checks below.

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

## Checks before returning

| Check | Passes when |
| --- | --- |
| Rules | every rule is one sentence that can be false (`TD-01`) |
| Levels | every rule has a level and its reason; none is in the browser only because it is visible (`TD-02`) |
| Boundaries | every range has its four boundary values, every collection empty, one and the maximum (`TD-04`, `TD-06`) |
| Classes and states | every set of classes has its invalid classes, every state machine an invalid transition (`TD-05`, `TD-08`) |
| Expected results | every one comes from the rule (`TD-10`) |
| Proof | every case names the change that turns it red (`TD-11`) |
| Gaps | every unanswered combination is a gap with its decider (`TD-07`) |
