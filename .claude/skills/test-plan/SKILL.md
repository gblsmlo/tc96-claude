---
name: test-plan
description: Use when a feature's contract or acceptance criteria must become a test plan before any code or test is written — "write the test plan for this feature", "plan the tests for this contract", "which scenarios and at which level", "unit, integration or e2e for these rules", or stage 2 of the delivery skill. Runs three passes in order — structure (test-management: area → feature → scenario, stable IDs, origin, gaps), risk (the riskiest scenarios first, a failure path per feature, the edge-case checklist) and proof (the level of each scenario, unit, integration or e2e, and the shape of the test that will prove it) — and writes `test-cases/<area>/<feature>.md` in the repository's own format, with each gap naming the test file that will fill it. Plans only; it never writes or runs a test. Not for writing the test file (bun-test-build, playwright-build), auditing an existing tree on its own (test-management) or reviewing a suite (bun-test-review, playwright-review).
tags:
  - skill
  - testing
  - test-plan
---

# test-plan

A test plan says what must be true when the work is done, and how each statement will be proven. It is written from the contract, never from the current code.

## Input

- The criteria: in the delivery, the `## Contract` rows of `plan.md` (`R1`, `R2`…) and the issue number. Elsewhere, the story or spec. With no criteria, ask where they are; never invent one.
- The place: the area, the feature file and the ID prefix. In the delivery they come from the brief; never pick or rename an area there.
- The repository's `test-cases/` index and one existing file, to copy its format.

## Pass 1: Structure (test-management)

Load `test-management` and follow its write mode for the tree, with these settings:

1. One file per feature, `test-cases/<area>/<feature>.md`. The repository's format wins: its language, its column names, its sections for gaps and retired scenarios (`## Gaps` / `## Lacunas`, `## Retired` / `## Aposentados`).
2. Each contract row gets at least one scenario. A scenario title is a sentence that can be false, with no "and" or "or".
3. IDs are `<PREFIX>-NN`, never renumbered or reused. Append to an existing file; never rewrite its rows.
4. Every scenario carries its origin in an **Origin** column (**Origem** in a pt-BR file), right after Scenario:
   - from a contract: `#<issue> R<n>`, such as `#136 R5`; several rows are separated by commas;
   - drawn from the code with no written criterion: `proposed`, and it is listed as a gap;
   - a row that predates the column: `—`.
   When the file has no such column, add it to the header and give the existing rows `—`.
5. Proof starts empty and every scenario is listed under the gaps section with who fills it: the acceptance tests.

## Pass 2: Risk

Read each row as an attacker and as production would, and add what it implies before the happy path is polished:

1. Order the scenarios of a feature by risk: what loses data, opens access or leaks another tenant's data comes first and is `critical`.
2. Each feature has at least one failure path, and each row's limit is a scenario on each side of the boundary (5 and 6 attempts, 29 and 31 minutes).
3. Walk the edge-case checklist for every row and add a scenario for each item that applies:
   - a missing or empty input (absent field, empty string, empty list);
   - a dependency that throws, times out or answers an error;
   - the boundary values (0, −1, the maximum, one past it);
   - async behavior: a rejection, a retry, a second submit, an expired token or link;
   - security and isolation: another tenant, a missing role, an account that must not be revealed (tag `security`).
4. A row no scenario can state as a sentence that can be false is a gap with who decides it, never a scenario you invent.

## Pass 3: Proof

For each scenario, decide the level and the shape of the test that will prove it. Pick the **lowest level that can prove the rule**:

| Level | Use when the rule is | Proven by |
| --- | --- | --- |
| `unit` | a pure rule: a schema, a calculation, a mapping, no I/O | a `bun test` on the function |
| `integration` | about data or HTTP: a stored row, a status and its body, a cookie, a query against a fresh database, a route through `app.handle`, a component render without a browser | a `bun test` against the real database or the app handler |
| `e2e` | about what only a browser shows: real focus and keyboard, navigation and redirects, a signed-in session across pages, the app server and the api together | one Playwright test |

- A test that mocks the framework's own runtime or request context to stay low does not prove the rule: go up a level.
- Mock only what is outside the system (an e-mail provider, a payment API, the clock). Never mock the rule under test or the database it writes.
- Each test follows Arrange, Act, Assert, and checks one behavior; more than three assertions is a sign of two scenarios.
- Data comes from a factory with overrides or the repository's seed, never from a shared mutable record.
- Time-based rules move the clock (`setSystemTime`) instead of waiting.
- Browser queries are by role and label, not by test id.
- The assertion comes from the criterion: a status with its body, a row with its fields, a refusal with nothing written. Ask of each planned test: "if I deleted the rule, would it still pass?" If yes, the assertion is too loose.

Write the Level column, and in each gap of pass 1 name the test file that will fill it and, when it matters, what it mocks (the clock, the mailer, a header). The test name starts with the scenario ID, such as `AUTH-SIGNIN-13 an unknown e-mail gets the same refusal`. In the delivery the e2e tests stay few and cheap: at most five per feature, sharing one sign-in.

## Output

1. The file `test-cases/<area>/<feature>.md` and its line in the `test-cases/` index.
2. **Tree**: area, feature, scenario count, and how many are `critical`.
3. **Matrix**: contract row → scenario IDs. Every row has one; every scenario's origin names a row.
4. **Gaps**, each with who decides it.

In the delivery, commit only `test-cases/`, staged by path: `test(<area>): add the test plan for <feature>`.

## Self-check

- [ ] Every contract row has a scenario, and every scenario's Origin names a row, `proposed` or `—`.
- [ ] No existing ID was renumbered or reused; the file kept its language and sections.
- [ ] Each feature has a failure path, both sides of each limit and its security rules.
- [ ] Each scenario sits at the lowest level that proves it, and e2e holds only what needs a browser.
- [ ] No planned test mocks the rule it proves.
- [ ] Every gap names who decides it.

## Sources

- Pass 1: `test-management` in this pack.
- Pass 2: adapted from the `testing` skill of iOfficeAI/AionUi (risk-first scenarios, a failure path per group, the edge-case checklist, the "delete the core logic" check).
- Pass 3: adapted from `javascript-testing-patterns` of wshobson/agents (Arrange-Act-Assert, mocking only external dependencies, factories with overrides, fake timers, semantic queries), translated to `bun test` and Playwright.
