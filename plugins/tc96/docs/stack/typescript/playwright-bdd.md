---
title: playwright-bdd
kind: guide
version: 1.0.0
description: "What playwright-bdd is, what it owns in a Bun project beside cucumber-js (the examples tagged @ui, run through the browser), which versions this guide targets and why its runner runs under Node, how it is set up (install, playwright.config.ts, the scripts, CI with Bun and Node), the commands that run one spec, one criterion and the check for missing steps, and where its API and its rules are. Read before adding Playwright end-to-end tests to a project or running the @ui examples of a spec."
origin: tc96-claude
local-changes: []
rules: [BDD, TEST, BUN-PKG, CUKE]
aliases:
  - playwright
  - "@playwright/test"
  - bddgen
  - end-to-end tests
  - "@ui"
docs: https://vitalets.github.io/playwright-bdd/
mcp: none
---

# playwright-bdd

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

playwright-bdd runs Gherkin feature files with the Playwright Test runner.
Its command `bddgen` reads the feature files, matches each step to a step
definition (a Cucumber Expression or a regular expression), and writes one
Playwright test file per feature into an output folder (`.features-gen` by
default). `playwright test` then runs those generated tests, with
Playwright's fixtures (`page`, `request`, custom fixtures), workers, sharding
and reporters. cucumber-js is not used to run them. The package is
`playwright-bdd`; it needs `@playwright/test`.

## 2. Responsibility

A project with this guide runs its feature files with two runners, split by
one tag:

| Example | Runner | Guide |
|---|---|---|
| tagged `@ui`: a journey, proven through the interface (`BDD-08`, `TEST-01`) | playwright-bdd, under Node | this guide |
| every other example: use-case, route, store | cucumber-js, under Bun | [cucumber.md](cucumber.md) |

The `@ui` tag goes on the `Example:`, or on its `Rule:` or `Feature:` when
every example under it is a journey; Gherkin tags are inherited. The text of
an example does not change with its runner (`BDD-05`): only the tag says
where it runs.

What playwright-bdd owns in a project:

- Generating and running the `@ui` examples, red before the build and green
  after it.
- Failing the generation when an `@ui` step has no definition.
- Reports of those runs: Playwright's own, and Cucumber's formats through
  `cucumberReporter`.

What playwright-bdd does not own:

- What an example says and how it is shaped: `BDD-*`.
- Which examples are journeys: `BDD-08`, `TEST-01`, and the Journeys registry
  of the project's `TESTING.md`.
- The examples without `@ui`: cucumber-js ([cucumber.md](cucumber.md)).
- Unit, integration and component tests written as code: `bun test`
  ([bun.md](bun.md)) and Storybook.

## 3. Version line

Written for `playwright-bdd` 10 with `@playwright/test` 1.66 (checked on
10.0.0 and 1.66.1 with Bun 1.5.0, Node 24.18.0 and `@cucumber/cucumber`
13.3.0, 2026-12-21). The npm registry gives
`playwright-bdd` the peer range `@playwright/test >=1.53` and the engine
`node >=20.18`; Playwright's installation page asks for Node.js 22, 24 or 26.

Bun and Playwright:

- Bun runs a package binary with the interpreter of its shebang. Playwright's
  and playwright-bdd's binaries name `node`, so `bun run <script>` and
  `bunx playwright test` run the runner under Node; only `--bun` puts it
  under Bun ([bunx](https://bun.sh/docs/cli/bunx),
  [bun run](https://bun.sh/docs/cli/run)).
- Playwright 1.65 added a runner under Bun, opt-in with
  `bunx --bun playwright test`. Its release notes list what it lacks: no
  watch mode, `--tsconfig` and the JSX options of `tsconfig.json` ignored,
  no custom ESM loaders, stack traces without async frames, console output
  missing from the trace and UI mode, and CI only on Linux.
- Open or unfixed reports under Bun: a config that fails to load with a
  `.esm.preflight` module error
  ([oven-sh/bun#28609](https://github.com/oven-sh/bun/issues/28609), open),
  and tests declared in a `forEach` over an inline array that are not found,
  `Error: No tests found.`
  ([microsoft/playwright#44673](https://github.com/microsoft/playwright/issues/44673),
  closed as not planned).
- playwright-bdd does not mention Bun in its README, changelog or issues.

Seen with the setup of § 4:

- `bun run bdd:ui` and `bunx bddgen` run under Node (`process.version`
  printed `v24.18.0`). With `bunx --bun`, `bddgen` and `playwright test`
  ran under Bun 1.5.0 and the one example passed.
- A UI step that imports `bun:sqlite` stops `bddgen` under Node, before any
  test runs:
  `Error: Only URLs with a scheme in: file, data, and node are supported by the default ESM loader. Received protocol 'bun:'`
  (`ERR_UNSUPPORTED_ESM_URL_SCHEME`). Under `--bun` the same import loads.
- `bddgen` writes only the examples the `tags` of the config select, and
  skips `_template.feature`. `--tags` on the command line replaces the
  config's `tags`: `bddgen --tags "@spec-<name>"` also generated the
  examples without `@ui` and failed on their steps. cucumber-js does the
  opposite: `--tags` on its command line narrows the `tags` of
  `cucumber.mjs`.
- A selection that matches no example generates nothing, and
  `playwright test` then ends with `Error: No tests found` and exit code 1.
- A step with no definition fails `bddgen` with exit code 1 and a snippet.
  With `missingSteps: 'skip-scenario'`, `bddgen` ends with 0 and the run
  reports `1 skipped`, `1 passed`, exit code 0. A `@fixme` tag gives the same
  result.
- `bddgen` deletes every `*.spec.js` under `outputDir`, a hand-written one
  in a subfolder included.
- Two scenarios that create the same task title on one server fail with
  `--repeat-each 2 --workers 2`:
  `strict mode violation: getByRole('row', { name: 'Write report' }) … resolved to 2 elements`.
  A title made unique per test, as in the steps below, passes.
- Without `tags: 'not @ui'`, cucumber-js also runs the `@ui` example (3
  scenarios instead of 2), at the use-case level, since the wordings match.

Inference: the `@ui` examples run under Node, with Bun as the package
manager. The Bun runner passed the spike, but Node is the runtime both
projects document and test, and the Bun runner lacks watch mode and
`--tsconfig`. The steps need no Bun API: a journey reaches the system
through its interface and its public API.

## 4. Setup

A single app runs:

```sh
bun add --dev --exact @playwright/test playwright-bdd
bunx playwright install --with-deps chromium
```

A monorepo declares both versions once in the root catalog (`BUN-PKG-06`)
and adds them as `"catalog:"` to `apps/playwright`, the tooling app of
end-to-end tests (`STRUCTURE.md`).

`playwright.config.ts`, at the root of a single app or in `apps/playwright`.
`features` points at the feature files beside their specs (`BDD-10`) and
skips `_template.feature`, as `cucumber.mjs` does; `tags` keeps only the
`@ui` examples; `steps` points at the folder the project's `TESTING.md` gives
for the steps of the interface, apart from the cucumber-js steps. In a
monorepo the paths start at `../../` and `featuresRoot: '../..'` keeps the
generated paths short.

```ts
import { defineConfig, devices } from '@playwright/test'
import { defineBddConfig, cucumberReporter } from 'playwright-bdd'

const testDir = defineBddConfig({
  features: 'docs/specs/**/[!_]*.feature',
  steps: ['test/ui/steps/**/*.ts', 'test/ui/fixtures.ts'],
  tags: '@ui',
})

export default defineConfig({
  testDir,
  fullyParallel: true,
  forbidOnly: !!process.env.CI,
  retries: 0,
  reporter: [['list'], cucumberReporter('html', { outputFile: 'reports/ui.html' })],
  use: { baseURL: process.env.BASE_URL ?? 'http://localhost:3000', trace: 'retain-on-failure' },
  webServer: { command: 'bun run dev', url: 'http://localhost:3000', reuseExistingServer: !process.env.CI },
  projects: [{ name: 'chromium', use: { ...devices['Desktop Chrome'] } }],
})
```

`cucumber.mjs` leaves the same examples out, so each example runs in one
runner only:

```js
export default {
  paths: ['docs/specs/**/[!_]*.feature'],
  import: ['test/steps/**/*.ts'],
  tags: 'not @ui',
  format: ['progress'],
}
```

The script, run through `bun run` and so under Node:

```json
{ "scripts": { "bdd:ui": "bddgen && playwright test" } }
```

`.gitignore` keeps out what the runner writes:

```text
.features-gen/
test-results/
playwright-report/
reports/
```

A step definition takes Playwright's fixtures as its first argument. The
scenarios share one running server, so a fixture makes the data of each
test unique:

```ts
// test/ui/fixtures.ts
import { test as base, createBdd } from 'playwright-bdd'

export const test = base.extend<{ named: (title: string) => string }>({
  named: async ({}, use, testInfo) =>
    use((title) => `${title} ${testInfo.testId}-${testInfo.repeatEachIndex}`),
})
export const { Given, When, Then } = createBdd(test)
```

```ts
// test/ui/steps/tasks.steps.ts
import { expect } from '@playwright/test'
import { Given, When, Then } from '../fixtures'

Given('the task {string} is open', async ({ request, named }, title: string) => {
  await request.post('/api/tasks', { data: { title: named(title) } })
})

When('Ana completes {string}', async ({ page, named }, title: string) => {
  await page.goto('/tasks')
  await page.getByRole('row', { name: named(title) }).getByRole('button', { name: 'Complete' }).click()
})

Then('{string} is shown as done', async ({ page, named }, title: string) => {
  await expect(page.getByRole('row', { name: named(title) })).toContainText('Done')
})
```

CI installs with Bun and runs the runner with Node (not run in the spike):

```yaml
- uses: oven-sh/setup-bun@v2
- uses: actions/setup-node@v6
  with: { node-version: 24 }
- run: bun ci                                   # BUN-PKG-02
- run: bunx playwright install --with-deps chromium
- run: bunx bddgen
- run: bunx playwright test --shard ${{ matrix.shard }}/${{ strategy.job-total }}
```

## 5. Commands

`bddgen --tags` replaces the `tags` of the config (§ 3), so each selection
names `@ui` again.

| Runs | Command |
|---|---|
| every `@ui` example | `bun run bdd:ui` |
| one spec | `bunx bddgen --tags "@ui and @spec-<name>" && bunx playwright test` |
| one criterion of a spec | `bunx bddgen --tags "@ui and @spec-<name> and @AC-<n>" && bunx playwright test` |
| missing steps | `bunx bddgen`: exit code 1 and a snippet per missing step |
| step patterns and where each is defined | `bunx bddgen export` |
| step patterns no example uses | `bunx bddgen export --unused-steps` |
| one part of the suite in CI | `bunx bddgen && bunx playwright test --shard <i>/<n>` |
| the same examples twice, in parallel | `bunx playwright test --workers 2 --repeat-each 2` |
| one example, with the browser shown | `bunx playwright test <generated file> --headed --workers 1` |

## 6. Where to look up the API

- playwright-bdd: configuration options, writing steps with fixtures,
  hooks, special tags, reporters, the `bddgen` command:
  [vitalets.github.io/playwright-bdd](https://vitalets.github.io/playwright-bdd/),
  source in [the docs folder of the repository](https://github.com/vitalets/playwright-bdd/tree/main/docs).
- Playwright Test: locators, web-first assertions, fixtures, configuration,
  sharding, CI:
  [playwright.dev/docs/intro](https://playwright.dev/docs/intro).
- Cucumber Expressions:
  [cucumber.io/docs/cucumber/cucumber-expressions](https://cucumber.io/docs/cucumber/cucumber-expressions/).
- No MCP server for Playwright is configured in this plugin (`mcp: none`).

## 7. Where its rules are

How an example is written: [bdd.md](../../foundations/bdd.md), `BDD-*`.
Which examples are journeys: `BDD-08`, `TEST-01`. How playwright-bdd is run
beside cucumber-js and how its steps are written: the skill `playwright-bdd`
(`PWBDD-*`), which applies this tool. This guide holds no rule.

## 8. Sources

- [playwright-bdd README](https://github.com/vitalets/playwright-bdd),
  [CHANGELOG](https://github.com/vitalets/playwright-bdd/blob/main/CHANGELOG.md),
  [configuration options](https://github.com/vitalets/playwright-bdd/blob/main/docs/configuration/options.md),
  [CLI](https://github.com/vitalets/playwright-bdd/blob/main/docs/cli.md),
  [API](https://github.com/vitalets/playwright-bdd/blob/main/docs/api.md),
  [special tags](https://github.com/vitalets/playwright-bdd/blob/main/docs/writing-features/special-tags.md):
  `bddgen`, `outputDir` and its cleanup, `missingSteps`, `tags`,
  `featuresRoot`, `createBdd`, `cucumberReporter`, the Cucumber runner
  removed in 7.0.0, Node 20 and Playwright 1.53 as minimums.
- Checked on 2026-12-21 with `playwright-bdd` 10.0.0, `@playwright/test`
  1.66.1, `@cucumber/cucumber` 13.3.0, Bun 1.5.0 and Node 24.18.0: every
  fact under "Seen" in § 3 and every command of § 5 but `--headed` was run in a throwaway
  Bun project with the setup of § 4, a Bun server, feature files under
  `docs/specs/`, cucumber-js steps under `test/steps/` and UI steps under
  `test/ui/steps/`. The CI job of § 4 was not run.
- npm registry, read on 2026-12-21: `playwright-bdd` 10.0.0 (engines, peer
  range), `@playwright/test` 1.66.1.
- [Playwright installation](https://playwright.dev/docs/intro): Node.js 22,
  24 or 26. [Release notes 1.65](https://playwright.dev/docs/release-notes):
  the runner under Bun and its limits.
  [Playwright CI](https://playwright.dev/docs/ci-intro): browsers installed
  with `--with-deps`.
- [bunx](https://bun.sh/docs/cli/bunx) and [bun run](https://bun.sh/docs/cli/run):
  shebangs and `--bun`. [setup-bun](https://github.com/oven-sh/setup-bun):
  installs Bun only.
- [oven-sh/bun#28609](https://github.com/oven-sh/bun/issues/28609),
  [microsoft/playwright#44673](https://github.com/microsoft/playwright/issues/44673),
  [microsoft/playwright#44892](https://github.com/microsoft/playwright/issues/44892):
  the state of the runner under Bun on 2026-12-21.
- [Gherkin reference](https://cucumber.io/docs/gherkin/reference/): tags and
  their inheritance.
