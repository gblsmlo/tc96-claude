---
title: Proposal — BDD with Cucumber in the delivery flow
kind: review
description: "Plan to adopt Behaviour-Driven Development with Cucumber in the tc96 harness: how Discovery, Formulation and Automation map onto the stages of fullstack-solo, the story template that replaces the spec's Sentence, the feature file shape with one @AC-n tag per criterion, the result of the cucumber-js spike under Bun, the docs, skill and stage changes to write, the order of the work and the owner's decisions. Read before adding Gherkin, cucumber-js or step definitions to the plugin or the templates."
status: applied
rules: [KNOW, WRITE, PLAN, TEST]
---

# Proposal: BDD with Cucumber in the delivery flow

## Contents

1. Goal
2. BDD in Cucumber's terms
3. Where BDD lands in fullstack-solo
4. The story template
5. The feature file
6. Spike: cucumber-js under Bun
7. What the change delivers
8. Order of the work
9. Decisions for the owner
10. Acceptance criteria
11. Sources

## 1. Goal

Every acceptance criterion of a delivery is written as a business rule with
concrete examples in Gherkin, and each example runs as an executable
specification. The person reads the examples at stop 1 and agrees on
behavior, not on test code; `proof-author` turns the same examples red before
the build; `build-judge` runs them green per criterion. The feature files stay
in the project as living documentation.

## 2. BDD in Cucumber's terms

Cucumber splits BDD into three practices
([cucumber.io/docs/bdd](https://cucumber.io/docs/bdd/)):

| Practice | Question | Produces |
| --- | --- | --- |
| Discovery | what it could do | shared understanding: rules, examples, questions, deferred stories |
| Formulation | what it should do | examples written in Gherkin, readable by people and by Cucumber |
| Automation | what it actually does | each example run as a test that fails first, then passes |

Discovery uses Example Mapping
([cucumber.io/docs/bdd/example-mapping](https://cucumber.io/docs/bdd/example-mapping/)):
a yellow card for the story, blue cards for its rules (the acceptance
criteria), green cards for the examples of each rule, red cards for the
questions nobody can answer in the session.

Formulation follows the Gherkin reference
([cucumber.io/docs/gherkin/reference](https://cucumber.io/docs/gherkin/reference/))
and the style guide
([cucumber.io/docs/bdd/better-gherkin](https://cucumber.io/docs/bdd/better-gherkin/)):
declarative steps that describe behavior, not the interface; one example
illustrates one rule; 3 to 5 steps per example; `Then` asserts an outcome
that comes out of the system.

## 3. Where BDD lands in fullstack-solo

Each practice already has a stage. BDD adds a format, not a stage.

| Practice | Stage of `fullstack-solo` | Today | With BDD |
| --- | --- | --- | --- |
| Discovery | 2 Plan, steps 2–3 of `delivery-plan`, and stop 1 | market baseline, `AC-n` table, Open questions, `A-n` | the same, read as Example Mapping: story, rules, examples, questions |
| Formulation | 2 Plan, step 3 | spec in Markdown | spec plus its `.feature` file, one `Rule` per `AC-n` |
| Automation | 2b Test-first, 3 Build, 5 Ship | `proof-author` writes red `bun test` files | `proof-author` writes step definitions and runs the scenarios red; `build-judge` runs them by `@AC-n` |

The Example Mapping cards map onto the spec as it is:

| Card | In the spec today | With BDD |
| --- | --- | --- |
| Yellow, the story | Sentence | Story: As a / I want / So that |
| Blue, a rule | a row `AC-n` of Acceptance criteria | a row of Rules, and a `Rule:` in the feature |
| Green, an example | none | an `Example:` under its `Rule:`, tagged `@AC-n` |
| Red, a question | Open questions, then `A-n` at stop 1 (`PLAN-03`) | unchanged |
| Deferred story | Out of scope | New stories (deferred) |

The "three amigos" of Discovery are the person, who owns the product, and the
agent, which plays developer and tester. Stop 1 stays the one point where the
person answers (`fullstack-solo` § How it runs).

Levels do not change. A step definition calls the lowest level that proves
its rule (`TEST-01`): the use-case with in-memory doubles for a domain rule,
the route for a contract, the interface only for a journey. Gherkin is how a
criterion is written; the level is how it runs.

## 4. The story template

Replaces the Sentence and the Acceptance criteria of
`templates/single/docs/specs/_template.md` and
`templates/capability/docs/specs/__c__/_template.md`. Landing, Actions,
Reaches and Out of scope stay as they are.

```markdown
# <Feature>

Status: planned · Domain: ... · PR: — · Feature file: <path>.feature

## Story

<!-- Who wants what, and why: the yellow card. Free text of the Feature in the feature file. -->

As a <role>
I want <capability>
So that <value>

## Rules

<!-- The blue cards. Each rule a sentence that can be false; its examples are the scenarios tagged with its id. Level: ../TESTING.md. -->

| # | Rule | Level | Proof (scenario) |
|---|---|---|---|
| AC-1 | <rule> | unit | <file>.feature @AC-1 |

## Questions

<!-- The red cards. Empty when the plan is done (PLAN-03). -->

| Question | Who decides |
|---|---|

## New stories (deferred)
```

The "As a / I want / So that" lines are not defined by Cucumber: the Gherkin
reference only says the free text under `Feature` has no meaning to Cucumber
and is shown by reporters. Inference: putting the story there keeps it beside
the examples in every report, because that free text travels with the
feature.

## 5. The feature file

```gherkin
@spec-<feature>
Feature: <Feature>
  As a <role>
  I want <capability>
  So that <value>

  Rule: AC-1 <rule sentence>

    @AC-1
    Example: <vivid name>
      Given <known state, past tense>
      When <one action>
      Then <outcome a person notices>
```

- `@spec-<feature>` on the `Feature` selects one spec; `@AC-n` on each example
  selects one criterion. Children inherit tags, so `--tags "@spec-x and
  @AC-1"` runs exactly the examples of one rule (§ 6).
- A `Scenario Outline` with `Examples` covers a rule whose examples differ only
  in data.
- `Background` holds at most the shared `Given` steps; low-level setup goes in
  hooks (`Before`), not in the text.

## 6. Spike: cucumber-js under Bun

Run on 2026-12-20 in `spikes/cucumber-bun/` of the branch
`spike/cucumber-bun`, with Bun 1.5.0, Node 26.13.0 and
`@cucumber/cucumber` 13.3.0. Command: `bun --bun cucumber-js`. Results in
`spikes/cucumber-bun/FINDINGS.md`.

| Check | Bun | Node |
| --- | --- | --- |
| `.ts` step definitions with no loader | works | works |
| Steps that import `bun:sqlite` | works | fails: `ERR_UNSUPPORTED_ESM_URL_SCHEME` |
| `--parallel 2` | fails: `supportCodeLibraryBuilder.default.reset` undefined on worker 0 | works |
| `--shard 1/2`, `--shard 2/2` | works | not run |
| Contract body that throws `not implemented` | red, exit 1, names the step `file:line` | — |
| Undefined step | exit 1, prints a snippet | — |
| Pending step | exit 1 (`strict` defaults to true) | — |
| `--dry-run` with an undefined step | exit 0 | — |
| Undefined steps counted in a dry run | `--format message`, lines with `"status":"UNDEFINED"` | — |
| `--format usage` in a dry run | lists each step pattern and where it is used | — |
| `--tags "@spec-x and @AC-n"` | runs one criterion | — |
| `# language: pt` | works | — |
| Formats json, html, junit, message | written | — |

What follows from it:

- The runner is cucumber-js under Bun. Node is ruled out for a Bun project:
  its steps cannot load code that uses Bun APIs.
- `--parallel` is never used under Bun; CI splits with `--shard`. Inference:
  locally a serial run is enough, because the spike's scenarios ran in about
  10 ms.
- A dry run is not a gate by its exit code. The gate counts undefined steps
  in the `message` output.

## 7. What the change delivers

| File | Kind | Holds |
| --- | --- | --- |
| `plugins/tc96/docs/foundations/bdd.md` | foundation, defines `BDD` | the three practices, the card-to-spec mapping of § 3, rules `BDD-*`: story shape, one example per rule, 3–5 steps, declarative steps, `Then` on observable output, one `@AC-n` per example, the level rule of § 3 |
| `plugins/tc96/docs/stack/typescript/cucumber.md` | stack guide (`KNOW-14`) | the card and the setup only: install, `cucumber.mjs`, folders, the scoped command |
| `plugins/tc96/skills/cucumber/` | skill, defines `CUKE` | writes, fixes and reviews feature files, step definitions, World and hooks; rules `CUKE-*`: `bun --bun`, no `--parallel`, `--shard` in CI, the undefined-step count of § 6, one World per scenario, typed `this`; `evals/trigger-queries.json` |
| `templates/single/docs/specs/_template.md`, `templates/capability/docs/specs/__c__/_template.md` | template | the story template of § 4 |
| `templates/single/docs/specs/_template.feature`, `templates/capability/docs/specs/__c__/_template.feature` | template | the feature file of § 5 |
| `templates/base/docs/TESTING.md` | template | a row for feature files and step definitions in "Where tests live and how they run" |
| `templates/base/knowledge.txt` | template | `bdd.md` and `cucumber.md` |
| `plugins/tc96/docs/README.md` | index | the new template files in the layout trees |
| `plugins/tc96/skills/delivery-plan/` | stage skill | step 3 writes the feature file; `PLAN-10`: each `AC-n` is a `Rule` with at least one example tagged `@AC-n`; `references/shapes.md`; `check_plan.py` checks the tags |
| `plugins/tc96/skills/delivery-plan/references/gates.md` | gate rows | a row that runs the dry run and finds no undefined step and no `AC-n` without an example |
| `plugins/tc96/skills/proof-author/` | stage skill | writes step definitions for the examples, runs them red by `@AC-n`; `allowed-tools` adds `Bash(bun --bun cucumber-js*)`; rules adds `CUKE` |
| `plugins/tc96/skills/build-judge/` | stage skill | a criterion row passes when its `@AC-n` scenarios pass |
| `plugins/tc96/skills/code-search/` | stage skill | lists existing step patterns (`--dry-run --format usage`) so new examples reuse them |
| `plugins/tc96/skills/project-audit/` | skill | L3 tooling: cucumber-js present, config, scoped command |
| `plugins/tc96/agents/fullstack-solo.md` | agent | layer Tests: `bun-test`, `cucumber`; stage 2b names the feature files |
| `plugins/tc96/bench-evals/solo-complete-task/` | eval | the request carries a story; graders check the feature file and its `@AC-n` tags |
| `bin/validate.sh` | gate | the `BDD` and `CUKE` prefixes are known |
| `tests/consumers/*`, `tests/fixtures/*` | consumers | rebuilt with `tests/smoke.sh --update` and `tests/audit.sh --update` |
| `plugins/tc96/.claude-plugin/plugin.json`, `CHANGELOG.md` | release | minor bump, one entry |

Each file declares `rules:` with major ranges (`KNOW-03`) and cites rules by
ID without restating them (`KNOW-01`).

## 8. Order of the work

Applied on 2026-12-20: every step is on `main`, released as `v0.24.0`.

| Step | Work | Waits for | Note |
| --- | --- | --- | --- |
| 0 | Spike | — | Done (§ 6): cucumber-js runs under Bun, without `--parallel`. #7. |
| 1 | `bdd.md` and `cucumber.md` | 0 | Every later file cites these two. Done in #8. |
| 2 | Skill `cucumber`, with its evals | 1 | Runs in parallel with step 3: separate folders. Done in #9. |
| 3 | Templates, docs index, `knowledge.txt`, rebuilt consumers and audit fixtures | 1 | Runs in parallel with step 2: separate folders. Done in #9. |
| 4 | `delivery-plan` (step 3, `PLAN-10`, shapes, `check_plan.py`) and its `plan-gate` row | 2, 3 | Ship together: the gate rows live in `delivery-plan`. Done in #10. |
| 5 | `proof-author`, `build-judge`, `code-search`, `project-audit` | 2, 3 | Done in #11. |
| 6 | `fullstack-solo` and the `solo-complete-task` eval | 4, 5 | Done in #13; it also fixed `cucumber.mjs` to skip `_template.feature`. |
| 7 | `bin/validate.sh`, then one dry run of `fullstack-solo` on `solo-complete-task` | 6 | Reported with lead time, judge rounds and plan growth. Done in #14: 16 min 48 s of agent time over 3 sessions, plan gate 5 rounds, build judge 1 round, criteria 13 → 26 rows, tasks 2 → 2. It found two faults: the feature file froze before the gate could ask a reword (fixed in #14, `PLAN-10`) and G12 found rule rows one round at a time (fixed in #15). |
| 8 | Release | 7 | Version, `CHANGELOG.md`, `git-ship`. Released as `v0.23.1` (#14), then `v0.24.0` (#15). |

## 9. Decisions for the owner

All five decided by the owner on 2026-12-20, as proposed.

1. **Runner.** Decided: cucumber-js under Bun (`bun --bun cucumber-js`),
   serial locally, `--shard` in CI. The other option, feature files read by
   `bun test` through `@cucumber/gherkin`, means writing and keeping a runner
   and loses Cucumber's reports.
2. **Gherkin language.** Decided: English, by `WRITE-12` (one language per
   corpus). The spike shows `# language: pt` works, so this is policy only.
3. **Where the feature file lives.** Decided: beside its spec,
   `docs/specs/<feature>.feature` (single app) or
   `docs/specs/<capability>/<feature>.feature` (monorepo), so story and
   examples are read together. Step definitions live where the project's
   `TESTING.md` puts tests.
4. **Which criteria are examples.** Decided: every `AC-n` is a `Rule` with
   examples. The other option keeps plain `bun test` proofs for criteria with
   no business meaning (a type, a lint rule) and uses Gherkin only for
   behavior.
5. **The spike branch.** Decided: this proposal and `spikes/cucumber-bun/`
   (without `node_modules` and `reports/`) ship on one branch; the spike
   folder is removed when step 2 lands.

## 10. Acceptance criteria

- Every file of § 7 exists, and `bin/validate.sh` passes.
- `bdd.md` defines `BDD-*` once; `cucumber`, `delivery-plan`, `proof-author`
  and `build-judge` cite those IDs and restate none (`KNOW-01`).
- A spec made from the new template has a Story, a Rules table and a feature
  file in which each `AC-n` has a `Rule` and at least one example tagged
  `@AC-n`; `check_plan.py` fails when one is missing.
- The plan gate fails when the dry run reports an undefined step.
- `proof-author` returns, per `AC-n`, the scenario `file:line` and a red
  reason quoted from a run of `bun --bun cucumber-js --tags`.
- No file in the plugin or the templates passes `--parallel` to cucumber-js.
- The dry run of § 8 step 7 goes from a story to an open PR whose scenarios
  pass per `@AC-n`.

## 11. Sources

- BDD and its three practices: <https://cucumber.io/docs/bdd/>
- Example Mapping: <https://cucumber.io/docs/bdd/example-mapping/>
- Discovery workshop: <https://cucumber.io/docs/bdd/discovery-workshop/>
- Better Gherkin: <https://cucumber.io/docs/bdd/better-gherkin/>
- Gherkin reference: <https://cucumber.io/docs/gherkin/reference/>
- Step definitions: <https://cucumber.io/docs/cucumber/step-definitions/>
- Hooks, tags, step results: <https://cucumber.io/docs/cucumber/api/>
- cucumber-js configuration, parallel, World, dry run:
  <https://github.com/cucumber/cucumber-js/tree/main/docs>
- Spike results: `spikes/cucumber-bun/FINDINGS.md` on branch
  `spike/cucumber-bun`
