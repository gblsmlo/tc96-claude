---
name: test-fundamentals
description: Use for the tool-agnostic side of testing, before writing a test or when a whole suite needs a verdict — "which level should this test be", "unit, integration or e2e", "should this be an E2E test", "which cases does this rule need", "what are the boundary values", "should this be a mock", "is this set of tests enough", "is our suite shaped right", "the suite is flaky and nobody trusts it", "what should we measure instead of coverage". Owns the 64 `TS-*` rules of testing fundamentals: picks the lowest level that proves each rule, decides what may be a double, derives the cases by technique (boundary values, invalid classes, invalid transitions, pairwise), proves each case can fail by breaking the code, and audits a suite's shape and health (level mix, flakiness, break detection, skips, escapes). Returns a case table, or a suite verdict with findings tied to `TS-*` IDs. The tool skills apply it and cite its IDs. Not for writing the test in a tool (bun-test-build, playwright-build, storybook-write), reviewing or diagnosing one tool's tests (bun-test-review, playwright-review, playwright-diagnose), organizing a managed set of cases (test-management), or scoped local runs (test-scope).
tags:
  - skill
  - testing
  - test-fundamentals
---

# test-fundamentals

The layer every testing skill stands on. It decides **what** to test, **at which level**, **with which doubles** and **whether it is enough**, and it judges a suite as a system. The tool skills say **how** in their tool and cite the `TS-*` IDs; they never restate the rule.

The rules live in [Test Fundamentals](../../docs/testing/test-fundamentals.md) § 4. This skill holds no rule text: it routes, decides and cites.

## When to use

| Task | Mode |
| --- | --- |
| a rule, a criterion or a function needs its level and its cases | **design**: steps 1 to 6 |
| a set of tests needs a verdict on whether it can fail | **design**: step 6 alone |
| a whole suite: its shape across levels, flakiness, trust, what to measure | **suite**: "The suite" below |

| Situation | Go to |
| --- | --- |
| writing the `bun test` file | `bun-test-build`, after this one |
| writing the browser journey | `playwright-build`, after this one |
| a story and its `play` | `storybook-write`, after this one |
| one tool's tests reviewed, or one failing test diagnosed | `bun-test-review`, `playwright-review`, `playwright-diagnose` |
| organizing cases as area → feature → scenario, a coverage matrix, smoke and regression lists | `test-management` |
| running only one folder's tests while coding | `test-scope` |

## Design

1. **What can go wrong.** Write it as one sentence that can be false, one rule per sentence: "a quantity outside 1 to 10 is refused". A sentence with "and" is two rules (`TS-CORE-01`).
2. **The level**, by the tree of [Test Fundamentals](../../docs/testing/test-fundamentals.md) § 3.1, with the reason written next to the rule: the cheapest level that still catches the defect (`TS-CORE-02`). A business rule is never E2E (`TS-NIV-02`); a component's visual state is a component test (`TS-NIV-07`).
3. **The doubles**, by § 3.2: never double what the test proves (`TS-CORE-03`); replace what crosses a process boundary in a small test (`TS-NIV-05`), the clock and randomness at every level (`TS-DUB-05`); keep persistence real when a controlled database is viable (`TS-DUB-08`). A mock of the framework's own runtime or request context never stands in for the browser: it proves the mock.
4. **The technique**, by the rule's shape (§ 3.3). A rule may need two:

   | The rule's shape | Technique | Cases |
   | --- | --- | --- |
   | a range or a size limit | boundary values (`TS-TEC-01`) | just below the minimum, the minimum, the maximum, just above the maximum |
   | groups the system should treat alike | equivalence classes (`TS-TEC-02`) | one per valid class and one per **invalid** class |
   | a collection | `TS-TEC-03` | empty, one element, the maximum allowed |
   | a string, text, an optional field, a date, a number | non-numeric boundaries | see the table below |
   | an output that depends on a combination of conditions | decision table | one row per distinct outcome; a combination the rule does not answer is a gap |
   | behavior that depends on the state before | state transition (`TS-TEC-04`) | every valid transition and the **invalid** ones: approve a draft, send twice |
   | a flow with loading, empty, error or recovery | states of the flow (`TS-TIPO-02`) | each state, by risk |
   | many independent parameters | pairwise or risk (`TS-TEC-09`) | every pair of values, or the combinations ranked by risk |
   | a flow an actor walks | use case | the main flow, each alternative, each exception |
   | a known failure of this kind of system | error guessing | the failure; then the check that would have caught it joins the checklist |

   | Boundary | Cases |
   | --- | --- |
   | string | empty, one character, the maximum length, above it |
   | text | leading or trailing space, accents, emoji, right-to-left |
   | optional | absent, `null`, present and empty |
   | date | end of month, leap year, time zone change, daylight saving |
   | number | zero, negative, floating-point precision |

5. **The cases**: each with its input, its expected result and why it exists (which class, which boundary, which transition). The expected result comes from the rule, never from what the code returns today; the assertion observes behavior, not implementation (`TS-CORE-07`). High cyclomatic complexity is a reason to split the function first, not a count of cases (`TS-TEC-06`).
6. **Proof that it can fail**, by § 3.4: for each case, name the change to the code under test that turns it red (swap `<` for `<=`, drop a condition, return `null`), never a change to the expected value. Before the set is called enough, break the code on purpose and watch it go red (`TS-TEC-08`, `TS-SUI-04`), where no one else's work is: a scratch copy, or a change reverted with a clean diff confirmed; a judge who did not write the code uses a scratch copy only. A case no plausible defect can turn red is deleted (`TS-SUI-10`). Coverage only finds what is not tested (`TS-CORE-05`, `TS-TEC-07`).

### Output

| Rule | Level and why | Doubles | Technique | Cases (input → expected, why) | Turns red when |
| --- | --- | --- | --- | --- | --- |

Then **Gaps**: each combination or class the rule does not answer, and who decides it (`TS-PROC-01`).

## The suite

A verdict on the suite as a system, never on one test's code. Read the test files and their run history; run nothing heavier than the tool skill's own listing or count command.

1. **Shape**, by § 3.6: the count of tests and the time per level, per module. The mass in E2E is a finding (`TS-NIV-04`); pyramid or trophy is chosen per module by where the complexity lives (`TS-NIV-08`). A business rule tested in E2E is a finding (`TS-NIV-02`), and so is a visual state reached by navigation (`TS-NIV-07`).
2. **Trust**: the flaky tests and their rate over reruns (`TS-CORE-04`); every retry configured as a fix (`TS-SUI-03`); fixed-time waits (`TS-SUI-07`); shared data and cleanup in the next test's setup (`TS-SUI-05`, `TS-SUI-08`); resources shared across workers (`TS-SUI-09`). The tool skill finds the instances (`bun-test-review`, `playwright-diagnose`); this verdict counts them and ranks them.
3. **Break detection**: sample the tests of the riskiest modules (`TS-PROC-09`) and break the code under them (step 6). A coverage target used as the quality gate is a finding (`TS-CORE-05`, `TS-PROC-10`).
4. **Debt**: each `skip` and `fixme` without a reason and a date or issue (`TS-SUI-11`); tests that break on a refactor with no behavior change (`TS-SUI-06`).
5. **Strategy**: the static layer counted (`TS-TIPO-08`); each non-functional requirement with a number and a test (`TS-TIPO-05`); automated a11y or security scans not declared as full coverage (`TS-TIPO-07`).

### Output

- **Shape**: a table of level × module with test count and time.
- **Findings**: one per line, `[high|medium|low] TS-ID — path or module — what was measured`. High: a flaky test with no owner, a retry as a fix, the mass in E2E, a test that cannot fail.
- **Not measured**: what needed a run or history that was not available.
- Last line: `Verdict: healthy | needs work | not trusted`.

## Self-check

- [ ] Every rule is one sentence that can be false, with "what can go wrong" stated.
- [ ] Every rule has a level and its reason; no rule sits in E2E because it is visible.
- [ ] Every double replaces something the test does not prove.
- [ ] Every range has its four boundary values; every collection has empty, one and the maximum.
- [ ] Every set of classes has its invalid classes; every state machine has an invalid transition.
- [ ] Every expected result comes from the rule.
- [ ] Every case names the change to the code that turns it red.
- [ ] Every finding of a suite verdict cites a `TS-*` ID and what was measured.

## References

- [Test Fundamentals](../../docs/testing/test-fundamentals.md): the model, the decision trees and the 64 `TS-*` rules.
- [Teste de Software](../../referencias/teste-de-software.md) and its six satellites (pt-BR): the reasoning, worked examples and sources behind each rule.
