---
title: cucumber-js
kind: guide
version: 1.1.0
description: "What cucumber-js is, what it owns in a Bun project, which version this guide targets and how it behaves under Bun, how it is set up (install, cucumber.mjs, the script, where feature files and step definitions live), the commands that run one spec, one criterion and a dry run, and where its API and its rules are. Read before adding cucumber-js to a project or running the feature files of a spec."
origin: tc96-claude
local-changes: []
rules: [BDD, TEST, BUN-PKG]
aliases:
  - cucumber
  - "@cucumber/cucumber"
  - feature files
  - step definitions
docs: https://github.com/cucumber/cucumber-js
mcp: none
---

# cucumber-js

## Contents

1. Definition
2. Responsibility
3. Version line
4. Setup
5. Commands
6. Where to look up the API
7. Where its rules are
8. Sources

## 1. Definition

cucumber-js is the JavaScript runner of Cucumber. It reads feature files
written in Gherkin, matches each step to a step definition by its text (a
Cucumber Expression such as `Ana completes {string}`, or a regular
expression), runs each example with a fresh World object as `this`, and
reports each step as passed, failed, undefined, pending or skipped. The
package is `@cucumber/cucumber`; its binary is `cucumber-js`.

## 2. Responsibility

What cucumber-js owns in a project:

- Running the examples of the feature files that [Behaviour-Driven
  Development](../../foundations/bdd.md) defines, red before the build and
  green after it.
- Selecting examples by tag (`@spec-<name>`, `@AC-n`), by file and line.
- Reporting which step failed, which steps have no definition, and which step
  patterns are used where.

What cucumber-js does not own:

- What an example says and how it is shaped: `BDD-*`.
- The level a step reaches and the doubles it uses: `TEST-01`, `TEST-05` and
  the project's `TESTING.md`.
- Unit and integration tests written as code: `bun test`
  ([bun.md](bun.md)).
- The examples tagged `@ui`, proven through the browser: playwright-bdd
  ([playwright-bdd.md](playwright-bdd.md)).

## 3. Version line

Written for `@cucumber/cucumber` 13 (checked on 13.3.0 with Bun 1.5.0 and
Node 26.13.0, 2026-12-20). Under Bun, with `bun --bun cucumber-js`:

- Step definitions in `.ts` load with no loader and no transpiler; steps can
  import code that uses Bun APIs (`bun:sqlite`). Under Node the same import
  fails with `ERR_UNSUPPORTED_ESM_URL_SCHEME`.
- `--parallel <n>` fails on every worker:
  `TypeError: undefined is not an object (evaluating 'supportCodeLibraryBuilder.default.reset')`.
  `--shard <i>/<n>` works.
- A run ends with exit code 1 on a failed, undefined or pending step
  (`strict` is on by default). `--dry-run` ends with 0 even when a step is
  undefined.

`bun cucumber-js` without `--bun` follows the binary's `node` shebang and runs
under Node.

## 4. Setup

A single app runs `bun add --dev --exact @cucumber/cucumber`. A monorepo
declares the version once in the root catalog (`BUN-PKG-06`) and adds it to
the root's `devDependencies` as `"catalog:"`, since one config runs every
feature file.

`cucumber.mjs` at the root. `paths` points at the feature files beside their
specs (`BDD-10`) and skips the files that start with `_`: `_template.feature`
has untagged placeholder steps, so `**/*.feature` runs it as one undefined
example and the run fails. `import` points at the step definitions, in the
folder the project's `TESTING.md` gives for them. `tags` leaves out the
examples tagged `@ui`, which playwright-bdd runs
([playwright-bdd.md § 2](playwright-bdd.md#2-responsibility)):

```js
export default {
  paths: ['docs/specs/**/[!_]*.feature'],
  import: ['test/steps/**/*.ts'],
  tags: 'not @ui',
  format: ['progress'],
}
```

The script runs the binary under Bun:

```json
{ "scripts": { "bdd": "bun --bun cucumber-js" } }
```

A step definition types its World with `this`, so a `function`, not an arrow
function, receives it:

```ts
import { When, World, setWorldConstructor } from '@cucumber/cucumber'

class TasksWorld extends World {
  tasks = new InMemoryTasks()
  last?: CompleteResult
}
setWorldConstructor(TasksWorld)

When('Ana completes {string}', function (this: TasksWorld, title: string) {
  this.last = completeTask(this.tasks, idOf(title))
})
```

## 5. Commands

| Runs | Command |
|---|---|
| every feature file | `bun run bdd` |
| one spec | `bun run bdd --tags "@spec-<name>"` |
| one criterion of a spec | `bun run bdd --tags "@spec-<name> and @AC-<n>"` |
| one example | `bun run bdd docs/specs/<name>.feature:<line>` |
| undefined steps, counted | `bun run bdd --dry-run --format message \| grep -c '"status":"UNDEFINED"'` |
| step patterns and where each is used | `bun run bdd --dry-run --format usage` |
| one part of the suite in CI | `bun run bdd --shard <i>/<n>` |
| reports for CI | `--format junit:<file> --format html:<file>` |

## 6. Where to look up the API

- The docs folder of the repository: configuration, World, hooks, filtering,
  formatters, dry run, sharding:
  [github.com/cucumber/cucumber-js/tree/main/docs](https://github.com/cucumber/cucumber-js/tree/main/docs).
- Step definitions and Cucumber Expressions:
  [cucumber.io/docs/cucumber/step-definitions](https://cucumber.io/docs/cucumber/step-definitions/),
  [cucumber.io/docs/cucumber/cucumber-expressions](https://cucumber.io/docs/cucumber/cucumber-expressions/).
- cucumber-js has no MCP server configured in this plugin (`mcp: none`).

## 7. Where its rules are

How an example is written: [bdd.md](../../foundations/bdd.md), `BDD-*`. How
cucumber-js is run under Bun and how its step definitions are written: the
skill `cucumber` (`CUKE-*`), which applies this tool. This guide holds no
rule.

## 8. Sources

- [cucumber-js README](https://github.com/cucumber/cucumber-js) and
  [docs](https://github.com/cucumber/cucumber-js/tree/main/docs):
  configuration files, `import`, `--parallel`, `--shard`, `--dry-run`,
  `strict`, World and `setWorldConstructor`.
- [Gherkin reference](https://cucumber.io/docs/gherkin/reference/): tags and
  their inheritance.
- Checked on 2026-12-20 with `@cucumber/cucumber` 13.3.0, Bun 1.5.0 and Node
  26.13.0: every fact of § 3 and every command of § 5 was run in a
  throwaway Bun project with the setup of § 4, feature files under
  `docs/specs/` and steps under `test/steps/`.
