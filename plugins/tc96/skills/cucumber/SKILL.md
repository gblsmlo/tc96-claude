---
name: cucumber
description: 'Writes, fixes or reviews the step definitions, World, hooks and cucumber.mjs that run the feature files of a spec with cucumber-js under Bun, against the CUKE-* rules it holds and the BDD-* rules. Use whenever a change, bug or review is about a feature file or a step, even if Cucumber is not named: a step reported undefined or ambiguous, a scenario that passes alone and fails after another, a step that cannot import a Bun API, a --parallel run that crashes, a dry run that passes with missing steps, a red proof for an @AC-n tag, or "review these steps". Not for how an example is worded (BDD-*), which level a step should reach (TEST-01), or tests written as code with bun test (bun-test).'
version: 1.2.0
defines: [CUKE]
rules:
  - BDD@^1
  - TEST@^1
---

# cucumber

Get the code that runs feature files right, in one of two modes. The rules are
below; the setup and the commands are in
[cucumber-js](../../docs/stack/typescript/cucumber.md) §§ 4–5; the API comes
from [the cucumber-js docs](https://github.com/cucumber/cucumber-js/tree/main/docs).
How an example is worded is [Behaviour-Driven Development](../../docs/foundations/bdd.md).

| Asked to | Mode | Changes files |
| --- | --- | --- |
| write, fix, set up steps, a World, hooks or `cucumber.mjs` | write | yes |
| review, audit, check | review | no |

## Stops and hand-overs

| Case | Do |
| --- | --- |
| The wording of an example breaks a `BDD-*` rule | Report it with the rule; the spec's author rewrites it. write never rewords an example to fit a step. |
| Which level a step should reach, or what to double | `BDD-08`, `TEST-01`, `TEST-05`; this skill writes the step once the level is chosen. |
| A step fails because the code under test is wrong | write: report it with the failing assertion; never weaken the step to pass. |
| `@cucumber/cucumber` is not installed | Ask before installing. |
| An example tagged `@ui`, its steps or `playwright.config.ts` | The skill `playwright-bdd` (`PWBDD-03`). |
| The project runs feature files with another runner | Out of scope; say so and stop. |

## Steps

1. **Setup.** Read `@cucumber/cucumber`'s version, `cucumber.mjs` (`paths`, `import`, `tags`), the `bdd` script and the project's `TESTING.md` (where step definitions live). A project file with `defines:` for `CUKE` (`grep -rlE "^defines:.*CUKE" docs`) wins over this skill; say so under `Open`.
2. **Scope.** write: the feature files named, else the spec's (`@spec-<name>`), their step definitions, the World and the hooks. review: the files named, else the diff (`git diff --name-only <base>...HEAD`) filtered to `*.feature`, the step folders and `cucumber.mjs`. review keeps `git status --short` for step 5.
3. **Vocabulary.** List the step patterns that exist and where each is used: `bun run bdd --dry-run --format usage`. write reuses a pattern before it adds one (`CUKE-07`).
4. **Apply the rules below.** review also scans for candidates; a hit is confirmed only by its rule line and reason:
   `grep -nE "=>\s*\{|this\.|--parallel|--no-strict|strict:\s*false|'pending'|^(let|const|var) |toBeDefined|toBeTruthy|assert\.ok|setDefaultTimeout|bun cucumber-js|npx cucumber-js" <files>`
5. **Prove it.**

   | Mode | Check | Passes when |
   | --- | --- | --- |
   | write | `bun run bdd --dry-run --format message \| grep -c '"status":"UNDEFINED"'` (`CUKE-03`) | prints 0 |
   | write | `bun run bdd --tags "@spec-<name> and @AC-<n>"` per criterion touched | red at the step that calls code not built yet, quoting its error; or green, and seen red at its `Then` with the rule broken in the code, then restored (`CUKE-12`) |
   | write | `bun run bdd --tags "@spec-<name>" --order random` | the same result as in order (`CUKE-10`) |
   | write | `scripts.typecheck`, else `bun check` | exit 0 |
   | review | every finding has `file:line`, the quoted line, an ID | none without them |
   | review | `git status --short` now and at step 2 | the same |

   Cannot run: `Not run`. The full suite runs in CI (`TEST-08`).

## Rules

Each rule: the kind (a project **decision**, or a **trap** that fails silently, only in the suite or only in CI), the rule, and why.

### Runs under Bun

- **`CUKE-01`** trap. The binary runs as `bun --bun cucumber-js`, through the `bdd` script; never `bun cucumber-js`, `bunx cucumber-js` or `npx cucumber-js`. Why: without `--bun` the binary's `node` shebang wins, and a step that imports a Bun API (`bun:sqlite`, `Bun.*`) fails with `ERR_UNSUPPORTED_ESM_URL_SCHEME`.
- **`CUKE-02`** trap. Never pass `--parallel` under Bun; CI splits the suite with `--shard <i>/<n>`. Why: every worker fails at start with `supportCodeLibraryBuilder.default.reset` undefined (cucumber-js 13.3.0, Bun 1.5.0).
- **`CUKE-03`** trap. A check for missing steps counts `"status":"UNDEFINED"` in `--dry-run --format message`; never the exit code of `--dry-run`. Why: a dry run ends with 0 when a step has no definition.
- **`CUKE-04`** decision. `strict` stays on: no `--no-strict`, no `strict: false`. Why: with it off, a pending step passes the run and a criterion counts as proven with no code behind it.

### Step definitions

- **`CUKE-05`** trap. A step or hook that reads `this` is a `function`, never an arrow function. Why: an arrow function has no `this` of its own, so the World is missing (`null` under Bun) and the step throws a `TypeError` only when it runs.
- **`CUKE-06`** trap. State a scenario builds lives on its World (`class … extends World`, `setWorldConstructor`, `this: TheWorld` on each step); never in a variable of the step file's module. Why: the module loads once per run, so its state leaks from one scenario into the next and the result depends on order (`TEST-07`).
- **`CUKE-07`** decision. One wording, one step definition. Before adding a pattern, `--format usage` lists the existing ones; a new example that says the same thing in other words reuses the existing pattern, and the example's author changes the wording. Why: two patterns for one action drift apart, and two that match one text make it ambiguous.
- **`CUKE-08`** decision. Patterns are Cucumber Expressions (`{string}`, `{int}`, `{word}`); a regular expression only where an expression cannot say it. Why: an expression converts the argument's type and reads like the step.
- **`CUKE-09`** decision. A step definition only translates: it maps the words to one call at the level of `BDD-08` and to one assertion; it holds no business rule and no branch on its own text. Why: logic in a step is code nobody tests, and the example stops being the proof of the rule.
- **`CUKE-10`** trap. What a scenario writes outside its World (a database, a temporary folder, a fake clock) is reset by a `Before` hook, tagged when only some scenarios need it; a scenario never depends on another having run. Why: it passes in file order and fails with `--order random` or `--shard`.

- **`CUKE-12`** trap. A `Then` compares the value or the refusal the example names, never only that an answer exists, or something that also holds when the `When` did nothing. Why: before the build every example stops at its `When` (`CUKE-11`), so a hollow `Then` is never reached while red, and turns green with the build whatever the code does.

### Red proofs

- **`CUKE-11`** decision. A proof written before the build calls the contract and lets its `not implemented` error fail the `When`; it never returns `'pending'` to stand for missing code. Why: the red reason must be the missing behaviour at the step that needs it, quoted in the proof table, not a marker that would turn red for any step.

## Report

```text
cucumber <write|review>: <scope>: <n> feature files, <n> step files; cucumber-js <version>, bun <version>
Changed: <file:line> — <what> (<ID>)                     # write
Findings: <file:line> — <ID> — `<line>` — <what breaks>  # review, silent failures first
Pass: <file>                                             # review
Checks: <command> → <time, scenarios, steps, passed, failed, undefined, pending, skipped>; Not run: <check, why>
Open: <wording that breaks BDD-*; project rules that differ; code bugs the steps found>
```
