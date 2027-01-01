---
name: playwright-bdd
description: 'Writes, fixes or reviews the step definitions, fixtures, hooks and playwright.config.ts that run the @ui examples of a spec through the browser with playwright-bdd and Playwright Test, beside cucumber-js, against the PWBDD-* rules it holds and the BDD-* rules. Use whenever a change, bug or review is about an end-to-end or browser step of a feature file, even if playwright-bdd is not named: bddgen reporting a missing step, an @ui example that also runs in cucumber-js, a journey that passes alone and fails in parallel, a step that waits with a timeout, a Playwright run that finds no tests under Bun, a step that imports bun:sqlite, a skipped scenario counted as proven, or "review the UI steps". Not for how an example is worded (BDD-*), which examples are journeys (TEST-01), examples without @ui (cucumber) or tests written as code with bun test (bun-test).'
version: 1.1.0
defines: [PWBDD]
rules:
  - BDD@^1
  - TEST@^1
  - CUKE@^1
---

# playwright-bdd

Get the code that runs the `@ui` examples right, in one of two modes. The
rules are below; the split between the two runners, the setup and the
commands are in [playwright-bdd](../../docs/stack/typescript/playwright-bdd.md)
§§ 2, 4 and 5; the API comes from
[the playwright-bdd docs](https://vitalets.github.io/playwright-bdd/) and
[Playwright's](https://playwright.dev/docs/intro). How an example is worded
is [Behaviour-Driven Development](../../docs/foundations/bdd.md).

| Asked to | Mode | Changes files |
| --- | --- | --- |
| write, fix, set up UI steps, fixtures, hooks or `playwright.config.ts` | write | yes |
| review, audit, check | review | no |

## Stops and hand-overs

| Case | Do |
| --- | --- |
| The wording of an example breaks a `BDD-*` rule | Report it with the rule; the spec's author rewrites it. write never rewords an example to fit a step. |
| An example is tagged `@ui` but a lower level proves its rule, or a journey has no `@ui` | `BDD-08`, `TEST-01`: report it; the spec's author moves the tag. |
| An example without `@ui`, or `cucumber.mjs` itself | The skill `cucumber`. |
| A step fails because the code under test is wrong | write: report it with the failing assertion; never weaken the step to pass. |
| `playwright-bdd` or `@playwright/test` is not installed, or no browser is | Ask before installing. |
| The project runs its journeys with another runner | Out of scope; say so and stop. |

## Steps

1. **Setup.** Read the versions of `playwright-bdd` and `@playwright/test`, `playwright.config.ts` (`defineBddConfig`: `features`, `steps`, `tags`, `outputDir`, `missingSteps`; `retries`, `fullyParallel`, `webServer`), the `bdd:ui` script, the `tags` of `cucumber.mjs` and the project's `TESTING.md` (where UI steps live, the Journeys registry). A project file with `defines:` for `PWBDD` (`grep -rlE "^defines:.*PWBDD" docs`) wins over this skill; say so under `Open`.
2. **Scope.** write: the feature files named, else the spec's (`@spec-<name>`), their `@ui` examples, the UI steps, the fixtures and the hooks. review: the files named, else the diff (`git diff --name-only <base>...HEAD`) filtered to `*.feature`, the UI steps folder and `playwright.config.ts`. review keeps `git status --short` for step 5.
3. **Vocabulary.** List the UI step patterns: `bunx bddgen export`; and the cucumber-js ones: `bun run bdd --dry-run --format usage`. write reuses a wording before it adds one (`PWBDD-08`).
4. **Apply the rules below.** review also scans for candidates; a hit is confirmed only by its rule line and reason:
   `grep -nE "bun:|Bun\.|--bun|waitForTimeout|textContent\(|innerText\(|locator\('[.#/]|xpath=|retries:\s*[1-9]|@retries|@only|@skip|@fixme|@fail|skip-scenario|fail-on-run|^(let|const|var) |worldFixture" <files>`
5. **Prove it.**

   | Mode | Check | Passes when |
   | --- | --- | --- |
   | write | `bunx bddgen` (`PWBDD-04`) | exit 0 |
   | write | `bun run bdd --dry-run --format message \| grep -c '"status":"UNDEFINED"'` (`PWBDD-03`) | prints 0: no `@ui` step leaks into cucumber-js |
   | write | `bunx bddgen --tags "@ui and @spec-<name> and @AC-<n>" && bunx playwright test --workers 2` per criterion touched | red at the step that reaches the missing behaviour, quoting its error; or green, and seen red at its `Then` with the behaviour broken, then restored (`TEST-03`) |
   | write | `bunx bddgen --tags "@ui and @spec-<name>" && bunx playwright test --workers 2 --repeat-each 2` | the same result as one pass (`PWBDD-11`) |
   | write | `scripts.typecheck`, else `bun check` | exit 0 |
   | review | every finding has `file:line`, the quoted line, an ID | none without them |
   | review | `git status --short` now and at step 2 | the same |

   Cannot run (no browser, no server): `Not run`. The full suite runs in CI (`TEST-08`).

## Rules

Each rule: the kind (a project **decision**, or a **trap** that fails silently, only in the suite or only in CI), the rule, and why.

### Runs beside cucumber-js

- **`PWBDD-01`** decision. `bddgen` and `playwright test` run under Node, through `bun run bdd:ui` or `bunx` without `--bun`; never `bunx --bun playwright test` or `bun run --bun`. Bun stays the package manager, and CI sets up both Bun and Node. Why: Node is the runtime Playwright and playwright-bdd document and test; Playwright's runner under Bun ignores `--tsconfig`, has no watch mode, and fails to find tests or to load the config in reported cases, even where a small project passes.
- **`PWBDD-02`** decision. A UI step, fixture or hook never imports a Bun API (`bun:*`, `Bun.*`), nor a module that does; it reaches the system through the browser and its public API (`request`). Why: under Node the import stops `bddgen` with `ERR_UNSUPPORTED_ESM_URL_SCHEME` before any example runs, and a journey that needs the store's internals is not proving what a person sees (`BDD-07`).
- **`PWBDD-03`** decision. An example proven through the interface carries `@ui` (on the `Example:`, or on its `Rule:` or `Feature:` when every example under it is a journey). `playwright.config.ts` has `tags: '@ui'` and `cucumber.mjs` has `tags: 'not @ui'`; each example runs in one runner. Why: without `not @ui`, cucumber-js also runs the `@ui` example, at the use-case level when the wordings match, so a journey counts as proven with no browser; without `@ui`, `bddgen` generates every example and fails on steps only cucumber-js defines. `bddgen --tags` on the command line replaces the config's `tags`, so a selection names `@ui` again.
- **`PWBDD-04`** trap. `missingSteps` stays `'fail-on-gen'`, the default; never `'skip-scenario'` or `'fail-on-run'`. The check for missing steps is the exit code of `bddgen`. Why: with `'skip-scenario'` a criterion with no step definition reports skipped and the run ends with exit code 0; `'fail-on-run'` moves the check from `bddgen` into the browser run.
- **`PWBDD-05`** trap. The `outputDir` (`.features-gen`) holds only generated files, is in `.gitignore`, and nobody edits it. Why: `bddgen` deletes every `*.spec.js` there before it writes, so a hand-written test or a fix in a generated file is lost on the next run.
- **`PWBDD-06`** trap. Committed feature files carry none of `@only`, `@skip`, `@fixme`, `@fail` or `@retries:<n>`; `retries` in `playwright.config.ts` is 0 and `forbidOnly` is on in CI. A flaky journey is quarantined (`TEST-06`). Why: `@fixme` and `@skip` leave the example out with exit code 0, `@only` runs one example and drops the rest, and a retry turns a flaky journey green.

### Step definitions

- **`PWBDD-07`** trap. Steps use the fixtures of `createBdd(test)`; state a scenario builds lives in a test-scoped fixture, never in a variable of the step file's module and never in a `worldFixture` World. Why: a worker loads the module once and runs many scenarios in it, so module state leaks from one scenario into the next and the result depends on which worker ran what.
- **`PWBDD-08`** decision. One wording, one step definition per runner. A UI step with the same text as a cucumber-js step means the same thing at another level (`BDD-08`) and gets its own definition in the UI steps folder; a new UI wording is added only after `bddgen export` and `--format usage` show no wording that says it. Why: two wordings for one action drift apart, and the example would read differently by runner.
- **`PWBDD-09`** decision. A step finds elements by what a person perceives: `getByRole`, `getByLabel`, `getByText`, else `getByTestId`; never a CSS class, an element path or XPath. It translates like a cucumber-js step (`CUKE-09`): one action, or one assertion. Why: a locator by role or label breaks only when what the person sees changes, which is when the example should fail (`BDD-05`, `BDD-07`).
- **`PWBDD-10`** trap. A `Then` asserts with a web-first assertion awaited on a locator (`await expect(locator).toHaveText(…)`, `toBeVisible`, `toHaveURL`); never reads `textContent()` or `innerText()` and compares, and never waits with `waitForTimeout`. Why: only web-first assertions retry until the page settles, so the other forms pass or fail by timing, often only on the slower CI machine.
- **`PWBDD-11`** trap. Data a scenario needs is created by its own `Given` or fixture, with values unique to the scenario (a title with the test id), or reset by a hook that runs per scenario; a scenario never depends on another having run. Why: the scenarios share one running server, and `fullyParallel` and `--shard` run them in any order and at once; two scenarios that create the same title fail with a strict mode violation (two rows match) only when they overlap.

### Red proofs

- **`PWBDD-12`** decision. A proof written before the build fails at the step that reaches the missing behaviour: the locator not found or the assertion not met, quoted in the proof table; it never uses `@fixme`, `test.fixme`, `test.skip` or an empty step to stand for missing code. Why: the red reason must be the missing behaviour at the step that needs it, as `CUKE-11` asks of cucumber-js proofs.

## Report

```text
playwright-bdd <write|review>: <scope>: <n> feature files, <n> @ui examples, <n> step files; playwright-bdd <version>, @playwright/test <version>, node <version>
Changed: <file:line> — <what> (<ID>)                     # write
Findings: <file:line> — <ID> — `<line>` — <what breaks>  # review, silent failures first
Pass: <file>                                             # review
Checks: <command> → <time, scenarios, passed, failed, skipped, flaky>; Not run: <check, why>
Open: <wording that breaks BDD-*; examples on the wrong level; project rules that differ; code bugs the steps found>
```
