---
name: test-management
description: Use when test cases need to be organized, written or audited as a managed set — "organize our tests by feature", "set up test management", "write the test cases for login", "audit our test cases", "which criteria have no test", "build a coverage matrix", "make a smoke and a regression list", "Testpad or TestRail". Structures cases as area → feature → scenario with stable IDs, one scenario per acceptance criterion, each with a type, a level and a priority, then writes or audits the tree, the criterion-to-proof matrix and the smoke and regression lists. Not for writing one automated test (bun-test-build), a flaky or slow suite (bun-test-review), a Playwright journey (playwright-build) or scoped local runs (test-scope).
tags:
  - skill
  - testing
  - test-management
  - audit
---

# test-management

A managed set of tests answers two questions: **what must be true** (the tree) and **what happened when we checked** (the execution). This skill builds and audits the first. It does not run anything.

## When to use

| Task | Mode | Steps |
| --- | --- | --- |
| no tree exists yet, or a feature has no cases | **write** | 0 → 1 → 2 → 3 → 5 |
| an existing tree needs a verdict or a coverage number | **audit** | 0 → 4 → 5 |
| the team has to pick a tool or a layout | **choose** | 0 → "Choosing the tool" |

| Situation | Go to |
| --- | --- |
| the level and the cases of a scenario, or the health of the whole suite | `test-fundamentals` |
| writing one automated `bun test` | `bun-test-build` |
| a flaky, slow or never-running automated test | `bun-test-review` |
| an end-to-end journey | `playwright-build` |
| running only the tests of one folder | `test-scope` |

## The model

| Level | What it is | Rule of thumb | Gets a result? |
| --- | --- | --- | --- |
| **Area** | A product capability: Authentication, Workspaces, Members | 5 to 12 in a product; named after a capability, never a screen | No: a roll-up |
| **Feature** | One flow a person uses: Login, Password reset, Invite a member | Over about 10 scenarios, split it | No: a roll-up |
| **Scenario** | One rule that can be true or false | One acceptance criterion, one verification; a title with "and" is two scenarios | **Yes** |

- Before the tree: the **origin** (a requirement, a story, an acceptance criterion).
- After the tree: the **execution** (passed, failed, blocked, not run, per release or per round).
- Area and feature never "pass". They show a count of the scenarios below them, such as "4 of 7 proven".

## Scenario fields

| Field | Content |
| --- | --- |
| ID | `<AREA>-<FEATURE>-<NN>`, such as `AUTH-LOGIN-02`. Stable: never renumbered, never reused |
| Scenario | What must be true, as a sentence that can be false |
| Origin | The criterion it comes from (id or link) |
| Type | `automated`, `manual` or `exploratory` |
| Level | `unit`, `integration` or `e2e`; for a manual scenario, the level it would have if automated |
| Priority | `critical`, `high` or `normal` |
| Tags | Cross-cutting: `smoke`, `regression`, `security`, `a11y` |
| Proof | Automated: the test file and name. Manual: `manual`. Empty is a gap |

## Rules

| ID | Rule | Why |
| --- | --- | --- |
| TM-01 | One acceptance criterion, one scenario. A criterion with no scenario is uncovered; a scenario with no criterion is suspect | It is the whole traceability chain |
| TM-02 | The title states what must be true, not what the person does. "Wrong password is refused with no session", never "Test login with wrong password" | A result is read against a statement |
| TM-03 | A title with "and" or "or" is split | One scenario gets one verdict |
| TM-04 | Each feature has a scenario for the happy path, the expected error and the limit (5 attempts, 1 hour, last owner). The cases inside a scenario come from `test-fundamentals` (`TS-TIPO-02`, `TS-TEC-01`) | The tree shows the three, so a missing one is visible |
| TM-05 | IDs are stable. A removed scenario is marked retired, its ID is never reused | Reports and history keep pointing at the same thing |
| TM-06 | The `Level` field is filled by `test-fundamentals` (`TS-CORE-02`, `TS-NIV-02`); a level the tree cannot justify is a `wrong-level` finding | The tree records the decision; it does not make it |
| TM-07 | An automated proof must fail if its criterion is false (`TS-TEC-08`, `TS-SUI-04`, applied by `test-fundamentals`). In the audit, an assertion looser than the criterion (a status without the body, "does not throw") is a `loose` verdict | The matrix reads `proves` only when the proof can fail |
| TM-08 | Tags are cross-cutting and never a folder. `smoke` is a short list of critical scenarios; `regression` is the whole area | Lists are built from tags, so no case is duplicated |
| TM-09 | A scenario that was not proven is written down as a gap with who decides it, never dropped | A hidden gap reads as coverage |
| TM-10 | Security and isolation rules get their own scenarios and the `security` tag: another workspace's data, a role escalation, an account that must not be revealed | They are the rules whose failure costs most |
| TM-11 | A fact in the audit is read from a file, a cell or a command output and cites it. An inference is labeled "Inference: X, because Y" | The reader must know what was verified |

## Step 0: Resolve the input

1. Find where the acceptance criteria live (stories, a spec, a PRD, a ticket). If nothing states them, ask one question: "Where are the acceptance criteria for this area?" Never invent criteria; a scenario drafted from the code alone is marked `proposed` and its Origin is a gap.
2. Find where cases live today (a tool export, a folder of files, only test names) and which automated tests exist for the area.
3. Fix the layout. Default: one file per feature, `test-cases/<area>/<feature>.md`, one table per file with the fields above. Any tool works if the three levels and the fields survive.

## Step 1: Name the areas

1. List the capabilities of the product (from the package or module names, the routes or the spec headings). One area each.
2. A capability that only exists to serve another is a feature of it, not an area.
3. Return the list to the person before writing cases; areas are the one decision that is expensive to change.

## Step 2: Name the features

1. One feature per flow a person can name in a sentence: Login, Password reset, Invite a member, Change a role.
2. Put the isolation or permission rules of an area in the feature they protect, or in one `Isolation` or `Permissions` feature when they cross several.

## Step 3: Write the scenarios

1. For each criterion write one sentence that can be false (TM-01, TM-02).
2. Add the error and the limit the criterion implies (TM-04), then the security rule if any (TM-10).
3. Fill type, level and priority (TM-06). Priority `critical` is for rules whose failure blocks access, loses data or leaks data.
4. Link each automated scenario to its test. Where there is none yet, leave Proof empty: it is a gap (TM-09).
5. Tag the smoke list: at most about ten `critical` scenarios that prove the product still opens, signs in and keeps data apart.

## Step 4: Audit

Run the probes in [templates.md](references/templates.md) when the layout is plain files, then read the rest by hand.

| Check | Finding class | Severity |
| --- | --- | --- |
| A criterion has no scenario | `missing` | high if the criterion is critical, else medium |
| A scenario has no proof (Proof empty) | `unproven` | high if the scenario is critical, else medium |
| A scenario has no origin | `orphan` | medium |
| A proof is looser than the criterion, or would still pass if the criterion were false (TM-07) | `loose` | high if critical, else medium |
| The level is higher or lower than the rule needs (TM-06) | `wrong-level` | medium |
| Two scenarios state the same rule | `duplicate` | low |
| The Proof names a file or test that no longer exists | `stale` | high |
| An ID is reused, repeated or renumbered (TM-05) | `unstable-id` | high |
| A title carries "and" or "or", or describes a step (TM-02, TM-03) | `title` | low |
| A feature has no error or no limit scenario (TM-04) | `thin-feature` | medium |
| A feature passes about 10 scenarios | `oversized` | low |
| Security or isolation has no scenario (TM-10) | `missing-security` | high |

Severity answers "what is lost if this stays", not "how long to fix".

## Step 5: Report

Return, in this order:

1. **Tree**: area → feature → scenario count, and the roll-up "proven / total".
2. **Coverage matrix**: criterion → scenario → proof → level → verdict (`proves`, `loose`, `missing`).
3. **Findings**, ranked high to low, each with the class, the cell or `file:line`, the criterion it breaks and the smallest fix. Facts first, inferences labeled (TM-11).
4. **Gaps** with who decides each.
5. **Smoke and regression lists** by tag.

Formats and a worked report are in [templates.md](references/templates.md) and [example.md](references/example.md).

## Choosing the tool

The structure is the same in every tool; only where it lives changes. This is general knowledge of the tools: check their current features and prices before deciding.

| Option | Fits | Cost |
| --- | --- | --- |
| Plain files in the repository | Mostly automated scenarios; the tree is versioned with the code | No built-in execution history or reports |
| Testpad-style grid | Small team, manual or exploratory work, a fast start | Light traceability and reporting |
| TestRail-style tool | Many features, audits, cross-release reports, links to a tracker | More effort to write and keep cases |

Default: plain files when most proofs are automated; a grid when most are manual and the team is small; a full tool when an audit or a report across releases is required. The tree moves between them without changing: area → folder or suite, feature → section, scenario → line or case.

## Self-check

Before returning a tree, answer every line:

- [ ] Every area is a capability, and the person saw the list.
- [ ] Every scenario has a stable ID, an origin or an explicit gap, a type, a level and a priority.
- [ ] No title carries "and" or "or", and none describes a step.
- [ ] Each feature has a happy path, an error and a limit.
- [ ] Each security or isolation rule has its own scenario.
- [ ] Each automated proof would fail if its criterion were false.
- [ ] The smoke list is short and tagged, not copied.
- [ ] Every gap names who decides it.

## References

- [templates.md](references/templates.md): the file layout, the coverage matrix, the report and four probes for plain files.
- [example.md](references/example.md): a tree for Login, Authentication, Members and Workspaces, a worked audit and an anti-pattern with its correction.
