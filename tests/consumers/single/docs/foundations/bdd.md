---
title: Behaviour-Driven Development
kind: foundation
version: 1.0.0
description: "How a spec's acceptance criteria are found and written as rules with concrete examples in Given/When/Then form, one feature file per spec, each example tagged with its criterion and run as its proof: the story, the four kinds of card, the shape of an example, the level a step reaches, and the BDD-* rules, tool-agnostic. Read before writing a spec, its feature file or the steps that run it."
origin: tc96-claude
local-changes: []
defines: BDD
rules: [TEST, WRITE]
aliases:
  - BDD
  - Gherkin
  - example mapping
  - specification by example
  - executable specification
---

# Behaviour-Driven Development

## Contents

1. The three practices
2. From cards to the spec
3. Rules (`BDD-*`)
4. The shapes: story and feature file
5. Antipatterns
6. Sources

## 1. The three practices

Behaviour-Driven Development finds what a feature must do through concrete
examples, writes those examples in a structured language people and tools
both read, and runs each one as a test that fails before the code exists
([cucumber.io/docs/bdd](https://cucumber.io/docs/bdd/)):

| Practice | Question | Produces |
|---|---|---|
| Discovery | what could it do | the story, its rules, an example per rule, the questions nobody can answer yet, the stories set aside |
| Formulation | what should it do | the examples written in Given/When/Then form in the feature file |
| Automation | what does it do | each example run as a test, red first, then green |

The practices do not add a level of test ([testing.md](testing.md)). An
example is how an acceptance criterion is written; its level is how it runs
(`BDD-08`).

## 2. From cards to the spec

Discovery is held as an example map: one card per item, by colour
([cucumber.io/docs/bdd/example-mapping](https://cucumber.io/docs/bdd/example-mapping/)).
Each card has one place in the spec and its feature file:

| Card | Holds | In the spec | In the feature file |
|---|---|---|---|
| Yellow | the story | Story | the free text under `Feature:` |
| Blue | a rule, the acceptance criterion | a row `AC-n` of Rules | a `Rule:` named by its id |
| Green | an example of one rule | — | an `Example:` under its rule, tagged with its id |
| Red | a question nobody in the room can answer | a row of Questions | nothing until it is answered |
| — | a story set aside as out of scope | New stories (deferred) | nothing |

A map with many red cards is a story not ready to build; a map with many
blue cards is a story too large for one spec.

## 3. Rules (`BDD-*`)

- **`BDD-01`** A spec opens with its story: who wants it, what they want and
  why (`As a` / `I want` / `So that`). The same three lines open its feature
  file, under `Feature:`. Why: the value is what decides between two
  examples that both pass.
- **`BDD-02`** Each acceptance criterion of a spec is a rule, a sentence that
  can be false, with a stable id `AC-n`; the feature file has one `Rule:`
  per criterion, its title starting with that id. Why: the reader of a
  failed example finds the criterion without a lookup table.
- **`BDD-03`** Each rule has at least one example, and each example carries
  the tag of its criterion, `@AC-n`; the `Feature:` carries `@spec-<name>`,
  the stem of its spec. Why: the tags select the proof of one criterion of
  one spec, which `TEST-02` asks for.
- **`BDD-04`** One example illustrates one rule. An example whose outcome
  depends on two rules is split, or its second rule is set in a `Given`.
  Why: when it fails, the tag must point to the one criterion that broke.
- **`BDD-05`** Steps describe behaviour in the domain's words, never the
  interface or the implementation: no selector, button, URL, table or
  function name. Test of a step: its wording would not change if the
  implementation did. Why: an example tied to the interface breaks on every
  redesign while the rule still holds.
- **`BDD-06`** An example has three to five steps: `Given` the known state,
  in the past tense and with no user action; one `When`, the action; `Then`
  the outcome. Data that differs between examples of one rule goes in an
  outline with an examples table. Why: a longer example hides which step
  carries the rule.
- **`BDD-07`** A `Then` asserts an outcome that leaves the system (the
  answer of a command, a refusal, what a screen shows, a message sent),
  never a stored row or an internal field. Why: an example that reads the
  store passes while the person sees the wrong thing (`TEST-03`).
- **`BDD-08`** A step definition drives the lowest level that proves its
  rule (`TEST-01`): the use-case with its doubles for a domain rule, the
  route for a contract, the interface only for a journey. Why: the wording
  stays the same at every level, so the level is chosen for cost, not for
  how the example reads.
- **`BDD-09`** A rule with an open question has no example. The question
  goes to the person who decides, and the rule is written when it is
  answered. Why: an example written over a guess becomes a test that proves
  the guess.
- **`BDD-10`** The feature file sits beside its spec, with the same stem
  (`<name>.md`, `<name>.feature`); the step definitions sit where the
  project's tests live. Why: the story and its examples are read and
  reviewed together.
- **`BDD-11`** The feature files are written in the corpus language
  (`WRITE-12`) and carry no `# language:` header unless a decision record
  changes it. Why: the step wording is matched as text; two languages for
  one step make two steps.
- **`BDD-12`** `Background:` holds only `Given` steps every example of the
  feature or rule shares, at most four. Setup a reader does not need to
  understand the rule (a clean store, a started server) is a hook of the
  runner, not a step. Why: a long background is read before every example
  and hides its starting state.

## 4. The shapes: story and feature file

The spec, in the project's spec template:

```markdown
## Story

As a project member
I want to mark a task as done
So that the team sees what is left

## Rules

| # | Rule | Level | Proof (scenario) |
|---|---|---|---|
| AC-1 | An open task becomes done | unit | complete-task.feature @AC-1 |
| AC-2 | A task that does not exist is refused | unit | complete-task.feature @AC-2 |
```

Its feature file, beside it:

```gherkin
@spec-complete-task
Feature: Complete a task
  As a project member
  I want to mark a task as done
  So that the team sees what is left

  Rule: AC-1 An open task becomes done

    @AC-1
    Example: Ana finishes the report
      Given the task "Write report" is open
      When Ana completes "Write report"
      Then "Write report" is shown as done

  Rule: AC-2 A task that does not exist is refused

    @AC-2
    Example: Ana completes a task nobody created
      When Ana completes "Ghost task"
      Then she is told the task was not found
```

## 5. Antipatterns

| Antipattern | Breaks | Instead |
|---|---|---|
| "When I click Save on the task form" | `BDD-05` | "When Ana completes the task" |
| "Then the tasks table has done = true" | `BDD-07` | "Then the task is shown as done" |
| One example with two `When` steps | `BDD-04`, `BDD-06` | two examples, or the first action as a `Given` |
| A rule with no `@AC-n` example | `BDD-03` | an example per rule, or the rule moved to Questions |
| Every example through the browser | `BDD-08` | the use-case for the rule; the browser for one journey |

## 6. Sources

- [BDD and its three practices](https://cucumber.io/docs/bdd/)
- [Example Mapping](https://cucumber.io/docs/bdd/example-mapping/): the four
  kinds of card.
- [Better Gherkin](https://cucumber.io/docs/bdd/better-gherkin/): declarative
  steps, the implementation test of `BDD-05`, `Then` on observable output.
- [Gherkin reference](https://cucumber.io/docs/gherkin/reference/): `Rule`,
  `Example`, outlines, tags and their inheritance, `Background`, the free
  text under `Feature`, `# language:`.
- Inference, in `BDD-01`: the story goes in the free text under `Feature:`
  because the reference gives that text no meaning to the runner and shows
  it in reports; it does not define a story format.
