# Changelog

Releases write the entries of this file; do not add one by hand. The entries up
to 0.37.0 were written by hand, and 0.38.0 to 0.52.0 have none.

## [0.55.0](https://github.com/gblsmlo/tc96-claude/compare/v0.54.0...v0.55.0) (2027-01-01)


### Features

* **test-audit:** check the CI gate and draw the path to the mix ([#63](https://github.com/gblsmlo/tc96-claude/issues/63)) ([0c31e92](https://github.com/gblsmlo/tc96-claude/commit/0c31e92da6a9a09f2c295f900c25d52b0d2fc39e))

## [0.54.0](https://github.com/gblsmlo/tc96-claude/compare/v0.53.0...v0.54.0) (2027-01-01)


### Features

* **visual-judge:** check step flows and confirm/cancel buttons ([6b7e24e](https://github.com/gblsmlo/tc96-claude/commit/6b7e24edc021b957b91792750ebcbbcff8644551))

## [0.53.0](https://github.com/gblsmlo/tc96-claude/compare/v0.52.0...v0.53.0) (2027-01-01)


### Features

* **git-ship:** open pull requests ready for review by default ([cd52b35](https://github.com/gblsmlo/tc96-claude/commit/cd52b356e1d0282b94c265a8df6291703339066a))
* **hooks:** run one check at a time under a memory and time limit ([02ef5b2](https://github.com/gblsmlo/tc96-claude/commit/02ef5b2f501111bd79985f1fee6c902268e55807))
* **test-audit:** audit tests by risk and stop hollow proofs ([#60](https://github.com/gblsmlo/tc96-claude/issues/60)) ([349d139](https://github.com/gblsmlo/tc96-claude/commit/349d139faf6762d01e86582b6a8ff4f390f69810))

## [0.37.0] and earlier

### Fixed

- Plugin 0.36.1: the comments of `biome-format.sh` and `storybook-server.sh` no
  longer name agents that do not exist, and the user rules (`home/AGENTS.md`,
  "Code comments") forbid naming who uses the code.
- Plugin 0.30.1: the template `.claude/settings.json` no longer blocks
  `.env.example` and `.env.local`, for reading or writing; `.env` and every
  other `.env.<name>` stay blocked. `project-audit` compares the new denies.
  What a project must change: replace `Read(./.env.*)` in its
  `.claude/settings.json` with the three `Read(./.env.[…]*)` lines of the
  template.
- Plugin 0.29.1: the `validate` job of CI runs on `ubuntu-26.04`, as the
  former workflow did; on `ubuntu-24.04` `shellcheck` failed `bin/validate.sh`
  with `SC2015` notes on the `[ … ] && [ … ] || …` guards of the hooks and of
  the `project-audit` script.
- Plugin 0.27.1: `tests/audit.sh` sorts in the C locale, so the
  `project-audit` template list it writes on a laptop matches the one CI
  compares; the list is rewritten in that order.

### Added

- Plugin 0.37.0: a delivery checks only what it changed. The local scope is the
  changed workspaces and the ones that declare one of them directly
  (`TEST-08`, Testing 1.1.0); indirect dependents and a change of the lockfile
  or a root config are CI's. One command holds it, `test:changed` in the root
  `package.json` (`TEST-10`): the stop hook `bun-verify.sh` runs it when the
  project has it, and so do `git-ship` 1.2.0, `build-judge` 1.4.0 and
  `fullstack-solo`. Without it, the hook keeps its loop over packages with the
  new scope and names the files left to CI. Pre-push checks the same scope and
  no longer the whole project (`TOOL-12`, Tooling 1.2.0; `lefthook.md` 1.1.0).
  `git-ship` does not repeat a check that passed on the same commit.
  `moon.md` 0.2.0 adds the local run and `MOON-09` to `MOON-11`. Plan:
  `docs/reviews/2026-12-24-scoped-delivery-checks.md`.
  What a project must change: declare `test:changed`, call it from the
  pre-push hook in place of the type check of the project, take the full suite
  out of the steps before a pull request, and check that CI runs the indirect
  dependents, and everything on a change outside the workspaces.
- Plugin 0.36.0: `sb-writer` defines what a Layout of a pattern is, another way
  to read or operate the same data, and puts a gate of four questions before
  each one (`decision-matrix.md` § 7). An optional part turned on or off is a
  control of `Default`, not a story; the plan and the review show the table of
  candidates; more than five stop and ask. `review.md` gains rows 30 and 31.
  Components of other layers keep their rules.
- Plugin 0.35.0: the foundation Evidence (`EVID-01` to `EVID-07`): a cause is
  shown by a proof and a counterproof made the same way, the outputs are kept
  outside the repository, and only a judge who did not make the claim says
  "proven". `claim-challenger` 1.1.0 is that judge: it takes the kind `cause`
  with an evidence folder, compares the two sides, repeats the observation, in
  the browser too, and looks for a rival cause. Its `scripts/evidence.sh` keeps
  the outputs with secrets masked; `tests/evidence.sh` proves it.
  `bug-hunter` 1.1.0 and `react-perf-hunter` 1.1.0 keep evidence and call the
  judge for every cause (`HUNT-08`, `REACT-SLOW-08`); `HUNT-03` is replaced by
  `EVID-01` and `EVID-05`. `browser-inspector` 1.1.0 keeps its outputs when the
  caller gives an evidence id. New projects receive the foundation.
- Plugin 0.34.0: the skill `react-perf-hunter` (`REACT-SLOW-01` to
  `REACT-SLOW-07`) finds why a React screen is slow by measuring it running.
  Its probe stands where React DevTools does and prints, for one interaction,
  what each component rendered and why, the avoidable renders, the time of the
  interaction, the long tasks, and listeners and timers that only grow. It
  looks for unknown performance bugs in one screen too, and hands a fix to
  `react-performance` with the measurement as its baseline.
  `tests/render-probe.sh` proves the probe, and `bin/validate.sh` runs it.
  `react-performance` 1.0.1, `react-review` and `bug-hunter` hand slow screens
  over to it.
- Plugin 0.33.0: two skills. `browser-inspector` (`BROWSE-01` to `BROWSE-07`)
  drives the running local app in a headless Chrome, through the
  `chrome-devtools` CLI pinned to 1.17.0, and returns facts: console errors at
  their source line, requests, page content, logged values, a trace. Its script
  opens local addresses only, masks secrets and keeps its files out of the
  project; `tests/browser.sh` proves it, and `bin/validate.sh` runs that.
  `bug-hunter` (`HUNT-01` to `HUNT-07`) reproduces a bug, proves its cause in
  any layer, looks for unknown bugs in one feature and, only when asked, fixes
  behind a test that was red first. `react-review` and `tanstack-review` 1.0.1
  hand over a symptom whose layer is unknown. Four bench cases
  (`bench-evals/bug-hunter-*`). Plan and results:
  `docs/reviews/2026-12-23-bug-hunter-browser-inspector.md`.
- Plugin 0.32.0: `git-ship` 1.1.0 defines `GH-12`: an issue is delivered by one
  PR, whose body has `Closes #<n>`, so the merge closes the issue; a PR that
  only relates to an issue has `Refs #<n>`. The PR templates, the merge
  preconditions and the commit rules cite it; commits carry only
  `Refs: #<n>`. After opening the PR, the skill confirms that GitHub linked the
  issue.
- Plugin 0.31.0: first version (0.x) of three stack guides, for a monorepo
  with a task runner and optional native apps: `stack/monorepo/moon.md`
  (`MOON-01` to `MOON-08`), `stack/typescript/expo.md` (`EXPO-01` to
  `EXPO-08`, `apps/mobile`) and `stack/rust/tauri.md` (`TAURI-01` to
  `TAURI-07`, `apps/desktop`). No project receives them yet: tc96-mono
  validates them first, by `docs/reviews/2026-12-23-native-apps.md`, which
  also replaces two decisions of the moon proposal.
- Plugin 0.30.0: `sb-writer` stands alone, for writing and for review. It
  stopped at its first step because it asked for `storybook-audit` and
  `storybook-test`, removed before it was added. Its scripts
  (`list-stories.mjs`, `flip-plays.mjs`) and the test and review guides now
  live in it (`references/tests.md`, `references/review.md`). A review reads
  and reports; stories are adjusted only when asked. Adding a story to a
  component that has some no longer audits them first. The description names
  Storybook and when to use the skill.
- Plugin 0.29.0: the skill `playwright-bdd` (`PWBDD-*`) and the stack guide
  `stack/typescript/playwright-bdd.md` run the examples tagged `@ui` through
  the browser with playwright-bdd 10 and Playwright Test, under Node with Bun
  as the package manager; cucumber-js keeps every other example
  (`tags: 'not @ui'`). `cucumber` 1.1.0 and `cucumber.md` 1.1.0 hand `@ui`
  over. New projects receive the guide, and `TESTING.md` lists both runners.
  `fullstack-solo` loads `playwright-bdd` for `@ui` examples and runs them at
  stage 4; `proof-author` 1.2.0, `build-judge` 1.3.0 and `code-search` 1.2.0
  write, judge and list `@ui` steps; the `AGENTS.md` templates point to
  `TESTING.md`, which names both runners and their skills.
  What a project must change: tag its journeys `@ui`, add `tags: 'not @ui'`
  to `cucumber.mjs`, and set up playwright-bdd as the guide's § 4 says.

- Plugin 0.28.0: user rules (`home/AGENTS.md`, "Code comments") add five
  rules: a rule the code must keep is a test, never commented-out code, a
  suppression names its rule and reason, comments of touched lines change in
  the same edit, and the code wins when a comment disagrees with it.

- Plugin 0.27.0: foundation Continuous Integration (`CI-01` to `CI-18`,
  `foundations/ci.md`): the four pillars Plan, Build, Test and Publish, one
  gate check as the only required check, the scope per event, a tree proven
  once, build once and publish what was proven, pinning, least privilege,
  short failures, how a delivery split into many pull requests avoids paying
  twice for one proof, and what a local run of the pipeline proves. New
  projects receive it (`knowledge.txt`); the glossary adds its terms.
  `KNOW-14` (Knowledge Layers 1.4.0) accepts `stack/<platform>/<tool>.md`
  for a tool with no language. First step of
  `docs/reviews/2026-12-21-ci-github.md`.
- Plugin 0.26.0: Accessibility 1.1.0 adds `A11Y-10` to `A11Y-16` (the WCAG
  2.2 rule set, rendered checks in a real browser, target size, keyboard
  paths as tests, reflow at 320 px, page rules on a page, a violation fails
  the build), the usability a build can prove and the checks by layer. Two
  stack guides, projected to every new project: `stack/typescript/storybook.md`
  (what Storybook owns in UI work, addon-a11y with `wcag22aa` and
  addon-vitest, usability tools) and `stack/a11y-checks.md` (without
  Storybook: bun lint with its 36 jsx-a11y rules, axe in the Playwright
  end-to-end tests, Lighthouse CI as an option). `sb-writer` reports a
  preview without `wcag22aa`. Plan and spike in
  `docs/reviews/2026-12-21-storybook-a11y-usability.md`.
- Plugin 0.25.0: `fullstack-solo` logs every deviation of a run (failed gate
  or judge round, red check, person correction, plan change, gap, retry, rule
  conflict) as a row of `docs/runs/<slug>/deviations.md` when it happens, with
  its cause, how it was resolved and the lesson it fed, so runs can be
  analysed together; a `rule-conflict` also goes to the PR's Open items.
  `MEMORY.md` lessons name the deviation they came from, and a lesson a rule
  now covers or made wrong is edited or deleted. The `solo-complete-task`
  eval expects the file. `docs/reviews/2026-12-20-bdd-cucumber.md` is marked
  applied, with the PR of each step.

## [0.24.0] - 2026-12-20

### Changed

- Plugin 0.24.0: `delivery-plan` 1.3.0 settles the rule IDs of `criteria.md`
  by family: for each foundation or project doc whose rules the tasks touch,
  every ID is a row or a line under a new "Not applicable" section, with the
  reason. `check_plan.py` reads the IDs each family defines in the project's
  `docs/` and prints a `PLAN-02` line with the missing ones, so `plan-gate`
  G12 no longer finds them one or two per round (3 extra rounds in the
  `fullstack-solo` dry run). G12 keeps the judgment: which families the tasks
  touch, and whether each Not applicable reason holds.

## [0.23.1] - 2026-12-20

### Added

- Plugin 0.23.0: `fullstack-solo` follows BDD: stage 2 writes each spec's
  feature file and names it at stop 1, stage 2b commits the step definitions
  `proof-author` writes, stage 4 runs the examples by `@spec-<stem>`, the Tests
  layer loads `cucumber`, and a feature file is never changed after the
  contract commit without the person (`PLAN-10`). The `solo-complete-task`
  eval scaffold now has cucumber-js, `cucumber.mjs`, the story spec template,
  `_template.feature`, a World and the BDD docs; new graders check the feature
  file and that its examples ran red before the build.

- Plugin 0.22.0: `proof-author` 1.1.0 writes the step definitions that run
  a spec's examples (loading `cucumber`), never edits the feature file, checks
  that no step is undefined (`CUKE-03`) and runs the examples red by
  `@spec-<stem>`, reporting scenario `file:line` per `AC-n`. `build-judge`
  1.1.0 passes an `AC-n` row only when its `@AC-n` scenarios run and pass,
  reports undefined steps as blocking and a feature file changed after the
  contract commit as high (`PLAN-10`), and reviews step definitions with
  `cucumber`. `code-search` 1.1.0 lists the step patterns that exist. The
  `project-audit` script checks `tool.bdd` at L3: `@cucumber/cucumber` at the
  root, a cucumber config, a `bdd` script with `bun --bun cucumber-js`, and no
  `--parallel` in it or in CI.

- Plugin 0.21.0: `delivery-plan` 1.1.0 writes the feature file beside each
  spec in its step 3 (story, one `Rule:` per `AC-n`, examples tagged
  `@AC-n`, existing step patterns reused) and gains `PLAN-10`: the examples
  are written before the contract commit and named at stop 1, whose message
  gains an `Examples:` line. `check_plan.py` checks the feature file beside
  each spec: present (`BDD-10`), `@spec-<stem>` on the Feature, the story
  lines, a `Rule:` and a tagged example per criterion, no tag for a
  criterion the spec lacks and no example under the wrong rule (`BDD-01` to
  `BDD-03`); a tag on a `Rule:` counts for its examples. `criteria.md` checks
  an `AC-n` row with `bun run bdd --tags`. `plan-gate` 1.1.0 judges the new
  row G13: the feature file parses in a dry run and its examples follow
  `BDD-04` to `BDD-07` and `BDD-09`. Undefined steps are expected at the
  plan gate, since step definitions come with `proof-author`.

- Plugin 0.20.0: the `cucumber` skill writes, fixes and reviews the step
  definitions, World, hooks and `cucumber.mjs` that run feature files under
  Bun, against its `CUKE-*` rules: `bun --bun cucumber-js`, no `--parallel`
  and `--shard` in CI, undefined steps counted in the message output, strict
  on, `function` steps, state on the World, one pattern per wording, thin
  steps, hooks that reset outside state, red proofs from the contract. New
  projects get a spec template that opens with a Story and lists Rules and
  Questions (`BDD-*`), a `_template.feature` beside it, and a `TESTING.md`
  table for feature files and step definitions. `check_plan.py` reads the
  new headings and the old ones. The spike folder `spikes/cucumber-bun/` is
  removed, as the plan decided.

- Plugin 0.19.0: the foundation Behaviour-Driven Development (`BDD-*`):
  the three practices, the example-map cards and where each goes in a spec,
  the story that opens a spec and its feature file, one `Rule:` per `AC-n`,
  one `@AC-n` tag per example, declarative steps, `Then` on observable
  output, and the level a step definition reaches (`TEST-01`). The stack
  guide cucumber-js: definition, responsibility, version line under Bun
  (`--parallel` fails, `--shard` works, `--dry-run` exits 0 on undefined
  steps), setup with `bun --bun cucumber-js`, and the commands for one spec,
  one criterion and a dry run; its rules go to the skill `cucumber`.
  Glossary 1.1.0 adds story, rule, example, feature file and step
  definition. Both docs are projected into every new project. The plan is in
  `docs/reviews/2026-12-20-bdd-cucumber.md`.

- Plugin 0.18.0: the `project-audit` skill audits an existing monorepo,
  read-only, against six adoption levels ordered from the least to the most
  impact: installed, current docs, tooling, stack, architecture, enforced.
  `scripts/audit.sh` prints one line per check (`pass`, `fail`, `decide`,
  `judge`, `skip`), the level reached and the next step; a `decide` line
  passes once a decision record carries `Audit: <key>`, and the skill lays out
  its gains and losses for the person to decide. `tests/audit.sh` proves the
  report on `tests/fixtures/legacy-monorepo` and on the monorepo consumer;
  `bin/validate.sh` runs it and shellchecks skill scripts. The plan is in
  `docs/reviews/2026-12-20-existing-project-adoption.md`.

- Plugin 0.17.0: the stack guides es-toolkit (`ESTK-*`), ts-pattern (`TSP-*`)
  and type-fest (`TFEST-*`): definition, responsibility, version line,
  setup from the Bun catalog, and their rules, each checked on es-toolkit
  1.54.0, ts-pattern 5.9.2, type-fest 6.0.3, TypeScript 7.1.2 and Bun 1.5.0.
  Projected into every new project. New projects also get
  `docs/REQUIREMENTS.md` (versions of the runtime, tools and libraries, and
  the compiler options, `exactOptionalPropertyTypes` included), pointed to by
  `AGENTS.md`. Data Flow 1.1.1: `DF-09` is verified by `match().exhaustive()`
  (`TSP-01`) or an exhaustive switch. Bun guide 2.0.2: the tsconfig of its
  setup sets `exactOptionalPropertyTypes`.

- Plugin 0.16.0: `hooks.json` runs `bun-format.sh` after every Edit, Write
  and MultiEdit (`TOOL-02`, `TOOL-10`); it stays silent in a project with no
  Bun format or lint config and no `typecheck` script that is `bun check`.
  `home/` splits into `CLAUDE.md` (`@AGENTS.md`) and `AGENTS.md`, linked into
  `~/.claude`; commit and PR attribution is off in `home/settings.json`; one
  machine adds the `tc96` directory marketplace in
  `machines/Gabriels-Mac-mini.settings.json`. New projects get Bun in the `AGENTS.md`
  commands and conventions, and deny `npm`, `npx`, `yarn`, `pnpm`,
  `bun install --force` and `bun pm cache rm`.

- Tooling 1.1.0, `TOOL-12`: type checking in three layers. File: `bun-format.sh`
  also runs `bun check --no-follow-imports` on the edited file when the
  project's `typecheck` script is `bun check`. Scope: `bun-verify.sh`, now in
  the plugin's `hooks.json`, type checks and tests the changed packages and
  their declared `workspace:` dependents, widened to every package by a root
  config file (`TEST-08`), with each package's `typecheck` and `test`
  scripts; it runs only in a Bun project after a code or config edit in the
  session, is silent when it passes and prints the commands to rerun when it
  fails (`TOOL-10`). Project: pre-push and CI (`bun check`, Lefthook guide
  1.0.1). Both hooks' messages follow `WRITE-10`. `tests/hooks.sh` proves the
  file and scope layers on a temporary Bun workspace, and that `bun check` at
  the root, the project layer's command, finds what the scope left out; it
  runs in `bin/validate.sh`, and CI installs Bun 1.5.0 for it.

- Plugin 0.15.0: the agent `fullstack-solo` (`claude --agent fullstack-solo`),
  which takes one delivery through search, plan, build, test and ship and
  writes the code itself, and its stage skills: `code-search`,
  `claim-challenger`, `delivery-plan` (`PLAN-*`, the plan gate rows and
  `check_plan.py`), `plan-gate`, `proof-author` and `build-judge`. Every new
  project gets `docs/runs/`, one folder per delivery run. The bench case
  `solo-complete-task` checks the agent on a small in-memory task. Out of
  scope: Storybook and new interfaces from scratch. The plan is
  `docs/reviews/2026-12-20-fullstack-solo-agent.md`.

- Plugin 0.14.0: the skill `git-ship` (commits as Conventional Commits and
  opens the PR, `--for agent|human`; `CC-*` and `GH-*` rules, three hooks). A
  release tag is `vX.Y.Z`, with no prefix (`GH-11`).

- Plugin 0.12.0: the stack guide Lefthook (`stack/typescript/lefthook.md`):
  definition, responsibility, version line (2.3.3), setup on a Bun project
  (`lefthook.yml` with pre-commit, commit-msg, pre-push and post-merge, the
  commit message script, CI, worktrees), what skips the hooks, and where its
  rules are (`TOOL-*`). Checked on Lefthook 2.3.3 and Bun 1.5.0. Projected
  into every new project.

- Plugin 0.11.0: the foundation Tooling (`TOOL-*`, 11 rules): one formatter
  per repository, the same scripts locally and in CI, checks that never write,
  silencing a rule only with a reason, a pinned toolchain, git hooks as a
  shortcut and never bypassed, what each git hook runs (pre-commit on staged
  files, commit-msg, pre-push, post hooks that only print) and how coding
  agents meet the checks. Projected into every new project; the plan of the
  stage is `docs/reviews/2026-12-20-tooling.md`.

- Plugin 0.10.0: the skills `react` (purity, hooks, Effects, state, refs,
  patterns, custom hooks, Suspense, Server Components, the entry point; 67
  rules), `react-performance` (measurement, memoization, the compiler,
  concurrency, bundle size; 34 rules) and `react-form` (Actions,
  `useActionState`, React Hook Form and how a form submits; 12 rules), which
  write and fix, each with its rules in its body, its trigger queries and its
  `references/examples.md` checked with `tsc --noEmit` and `bun test`
  (`react-performance` also with `vite build`); and `react-review`, which
  reviews or debugs React code read-only, with probes and a symptom-to-cause
  table, citing the rules of the other three. `REACT-PAT-11` (a list key is
  the item's identity) is new, and `REACT-PAT-12` (`&&` with a number) is the
  old `REACT-BP-22`.

- Plugin 0.9.0: the skills `tanstack-query` (`TSQ-*`, 47 rules) and
  `tanstack-router` (`TSR-*`, 75 rules), which write and fix, each with its
  rules in its body, its trigger queries and its `references/examples.md`
  (one invoices app, checked with `tsr generate`, `tsc --noEmit`,
  `vite build` and `bun test`); and `tanstack-review`, which
  reviews or debugs Query and Router code read-only, with probes and a
  symptom-to-cause table, citing the rules of the other two.

- Plugin 0.8.1: `elysia/references/examples.md` (an app and its Eden
  client) and `bun-test/references/examples.md`, checked with
  `tsc --noEmit` and `bun test`; both skills open the matching section
  before writing and compare against it in review.

- Plugin 0.7.0: `zod/references/examples.md` and
  `drizzle-schema/references/examples.md`: the canonical code of each skill,
  one section per boundary or schema change, each naming the rules it
  applies, checked with `tsc --noEmit`, `drizzle-kit generate` and
  `bun test`. Both skills open the matching section before writing; `zod`
  2.1.0 compares against it in review mode.

- Plugin 0.7.0: the skills `drizzle-query` (`DRZ-QUERY-*`),
  `drizzle-transaction` (`DRZ-TX-*`) and `drizzle-zod` (`DRZ-ZOD-*`), each in
  two modes, write and review, with its rules in its body, its canonical code
  in `references/examples.md` and its trigger queries.
- Plugin 0.7.0: `mono-write/references/examples.md`: one feature through one
  capability vertical, a section per node of the placement table, checked in
  a bun workspace with `tsc --noEmit`, `drizzle-kit generate` and `bun test`.
  `mono-write` writes each node in its shape; `mono-review` names it in a
  finding's fix.

- Plugin 0.5.0: `mono-write` writes one feature inside its capability's
  vertical of a monorepo, and `mono-review` reviews a diff, a capability or
  the whole monorepo against `ARCH`, `ARCH-APP` and `DF-MONO`, read-only.
  Both read the project's projected docs and depend on no other skill or
  agent.
- `plugins/tc96/`: the skills, docs and hooks of the tc96 plugin source,
  with `defines:` in every rule home and `rules:` in the skills that cite IDs.
  Brought in unreviewed; `bin/validate.sh` fails on undefined rule IDs until
  `docs/reviews/2026-12-19-knowledge-layers.md` is done.
- `docs/reviews/`: the pending review of the knowledge-layers work, with the
  rules found defined twice.

- `templates/base/docs/foundations/writing.md`: the project's copy of Writing
  (`WRITE-*`), listed in the foundations index, the docs index and the
  foundations changelog.
- `bin/validate.sh` fails when a skill, agent or hook cites a rule ID that no
  definition home defines (`KNOW-11`). A foundation, a tool guide or a skill's
  rules catalog counts as a home only when its frontmatter has `defines:` with
  the ID's prefix; the foundations and stack guides of the templates declare it.
- `templates/base/docs/foundations/`: the disciplines copied into each
  project (Feature Architecture, its mental model, Data Flow with monorepo
  and BFF, Schema First, from tc96 plugin docs 0.9.0) plus new Testing,
  Accessibility, Performance, Documentation and a glossary, with a combined
  changelog. Each carries `version`, `origin` and `local-changes`.
- `templates/base/docs/stack/`: tool guides (lint enforcement split from
  Feature Architecture § 13, test scope, `bun test`, React feature folder,
  TanStack Router search params).
- `templates/base/docs/decisions/`, `DATA.md` and `OPERATIONS.md`;
  `templates/single/docs/BACKEND.md` and `templates/single/specs/_template.md`.
- `bin/validate.sh` fails on a relative link in a consumer project whose
  file does not exist.
- `docs/foundations/`: the harness's own foundations. Knowledge Layers
  (`KNOW-*`: one home per rule, in a foundation, a tool guide or a skill's
  rules catalog; precedence between docs, skills, agents, hooks and
  references; search over vector retrieval) and Writing (`WRITE-*`:
  frontmatter, stable IDs, self-contained sections, descriptions and error
  messages).

### Changed

- Plugin 0.13.0, breaking: `bun-test` 3.0.0 removes `BUN-TEST-14`,
  `BUN-TEST-20` and `BUN-TEST-27`: on Bun 1.5.0 a `seed` without `randomize`
  is a config error, fake timers move `Date`, and `coverageThreshold` fails
  the run with any reporter. `BUN-TEST-34` replaces `BUN-TEST-20`: reset the
  clock and fake timers after each test, since both stay on for the rest of
  the file. The Bun guide 2.0.1 lists the removals; the examples follow.

- Plugin 0.10.0, breaking: 20 of the 21 files of `docs/stack/react/` become
  the guide `docs/stack/typescript/react.md` (1.0.0), with definition,
  responsibility, version line, setup and where the API and the rules are.
  The rules move into the skills `react`, `react-performance` and
  `react-form`; 60 rules are removed (aliases, mistakes that fail loudly,
  rules folded into others, and best practices that do not apply to a Vite
  client or are not about performance), each listed in the guide's § 7.
  `react-js.md` no longer restates its leaves, so `bin/validate.sh` drops its
  list of allowed duplicate IDs. `react-feature-folder.md` (`REACT-ARCH-*`)
  stays and is projected as 1.0.1, naming the skills that cite it.

- Plugin 0.9.0, breaking: the 16 files of `docs/stack/tanstack/` become two
  guides, `docs/stack/typescript/tanstack-query.md` and
  `tanstack-router.md` (2.0.0), with definition, responsibility, version
  line, setup and where the API and the rules are. The rules move into the
  skills `tanstack-query` and `tanstack-router`; 8 `TSQ-*` and 27 `TSR-*`
  rules are removed (aliases, mistakes that fail loudly, rules folded into
  others), each listed in its guide's § 7. Projects get `tanstack-router.md`
  in place of `tanstack-router-search-params.md`; `STORAGE.md`,
  `FRONTEND.md` and the stack index point to it. `react-bundle.md` cites
  `REACT-EFFECT-06` in place of the removed `TSR-LOAD-01`.

- Plugin 0.8.1: the `mono-write` examples follow `DF-MONO-*` and
  `ELYSIA-*`: `@elysia/eden`, a client call that encodes each answer by
  status, a session plugin, route tests through `app.handle`, 401 declared,
  and the idempotency key stored with a payload hash in the store's
  transaction. Feature Architecture 1.0.1 (§ 10 fills the port with the
  contract's status, not a bare `.ok`), its worked example 1.0.1 (§ 9 follows
  those examples), Mental Model 1.0.1 (the client calls in `lib/`), Data Flow
  monorepo 1.0.1 (no `tx` in the use-case, the key in the store, staged
  coercion of a numeric param), Data Flow BFF 1.0.1 (`idempotency-key-reused`
  throws), the Eden guide 1.0.1 and the React form guide (`elysia`, not
  `elysia-schema`). The foundations index shows the current versions.
- Plugin 0.8.0: Bun, Elysia and Eden become one stack guide each,
  `docs/stack/typescript/bun.md` (2.0.0), `elysia.md` (2.0.0) and `eden.md`
  (1.0.0): definition, responsibility, version line, setup and where to look
  up the API. The skill `bun-test` holds the 27 `BUN-TEST-*` rules and the
  skill `elysia` the 48 `ELYSIA-*` rules of the server and its Eden client,
  each in two modes, write and review. The runtime, package, build and deploy
  rules (`BUN-CORE`, `RT`, `PKG`, `BUILD`, `SYS`, `HTTP`, `DATA`) stay in the
  Bun guide, since no skill applies them. Only project decisions and silent
  traps are kept: 18 `BUN-*` and 3 `ELYSIA-*` rules are removed and the
  guides list them. The folders `docs/stack/bun/` and `docs/stack/elysia/`
  are gone, with the rule IDs they defined twice; projects get
  `stack/typescript/bun.md` instead of the seven `bun-tests*.md` guides.
  Schema First 1.0.5 names the skill `elysia`.
- Plugin 0.7.0: `ZOD-SCHEMA-03` writes the staged number as
  `z.coerce.number<string>()`; the bare form does not type-check as a
  `.pipe()` target on zod 4.6.7.
- Plugin 0.7.0: the Drizzle guide 2.1.0 no longer holds `DRZ-QUERY-*`,
  `DRZ-TX-*` and `DRZ-ZOD-*`; § 8 names the skill of each. `drizzle-schema`,
  `zod`, the Zod guide, the React guides and Schema First 1.0.4 point to the
  new skills.
- Plugin 0.6.0: Drizzle and Zod become one stack guide each,
  `docs/stack/typescript/drizzle.md` (2.0.0) and
  `docs/stack/typescript/zod.md` (3.0.0): definition, responsibility, version
  line, setup and where to look up the API (official docs). Only the
  rules that are a project decision, a silent trap or enforced by a hook are
  kept; 20 `DRZ-*` and 17 `ZOD-*` rules are removed (`DRZ-RQB-*` entirely)
  and each guide lists them. The `DRZ-*` rules stay in the Drizzle guide until
  a skill applies them. The folders `docs/stack/drizzle/` and
  `docs/stack/zod/` are gone.
- Plugin 0.6.0: the skill `zod` replaces `zod-write` and `zod-review`: one
  skill in two modes, write and review, with the 19 `ZOD-*` rules in its body,
  so they are in context whenever it runs. `zod-migrate` holds
  `ZOD-MIGRATE-06` and cites `zod` for the rest. Their trigger queries are
  merged into `zod/evals/`. `drizzle-schema`, `mono-review`,
  `block-remote-db.py`, the `zod-async-signup` eval and Schema First 1.0.3
  point to the new homes. `KNOW-01`, `KNOW-03` and `KNOW-14` move a tool's
  rules into the skill that applies it; Writing 1.1.0 adds `docs` and `mcp`
  to a stack guide's frontmatter.
- Plugin 0.4.0: `plugins/tc96/docs/` takes the layout of a project's `docs/`.
  Foundations move to `foundations/` (`feature-architecture*.md`,
  `data-flow*.md`, `schema-first.md`; the Data Flow and Schema First
  changelogs become the "History" of each doc's "Versions" section), and
  tool guides to `stack/<tool>/`
  (`testing/test-scope.md` is `stack/test-scope.md`). Links in the docs, the
  `zod-*` and `drizzle-schema` skills and the `block-remote-db` hook follow.
- Plugin 0.4.0: Feature Architecture has one origin,
  `plugins/tc96/docs/foundations/feature-architecture.md` (`ARCH`,
  `ARCH-APP`), with its example, mental model, `stack/lint-enforcement.md` and
  `stack/react/react-feature-folder.md`. `bin/new-project.sh` projects them
  into a new project from `templates/base/knowledge.txt`; the template copies
  are removed and the project file is `docs/foundations/feature-architecture.md`.
- Plugin 0.4.0: every foundation and stack guide has one origin in
  `plugins/tc96/docs/`. Data Flow (with its monorepo and BFF notes), Schema
  First, Testing, Accessibility, Performance, Glossary, `stack/test-scope.md`,
  `stack/bun/bun-tests*.md` and `stack/tanstack/tanstack-router-search-params.md`
  moved or merged there; Writing moved from `docs/foundations/`. Documentation
  is now `plugins/tc96/docs/README.md` (1.1.0), the index of a project's
  `docs/`, and replaces `templates/base/docs/README.md`. `templates/base/knowledge.txt`
  lists 24 files; `templates/base/docs/foundations/` and `stack/` keep only
  their `README.md`. The files' own "History" sections replace the
  per-discipline changelogs.
- `bin/validate.sh` fails on a rule ID defined in two files (with an explicit
  allow-list of known duplicates in the Bun, Elysia and React summary guides),
  on a template that defines rules or holds a foundation or stack guide, on a
  `knowledge.txt` path that does not exist or a foundation that is not listed,
  and on a link in `plugins/tc96/docs/` that is broken or leaves that folder.
  `tests/smoke.sh` compares each projected file with its origin (`KNOW-12`).
- Knowledge Layers 1.1.1: KNOW-12 is enforced by `bin/validate.sh`.
- Knowledge Layers 1.1.0: layers renamed Foundation, Stack guide and Map;
  `KNOW-02` rewritten; new `KNOW-12` (one tracked position) and `KNOW-13`
  (one layout). The README and `AGENTS.md` "Doc layers" sections are removed.
- `templates/single/AGENTS.md` and `templates/monorepo/AGENTS.md` state which
  source wins when two disagree.
- Templates link only to files inside the project: every link to the tc96
  plugin on GitHub now points to `docs/foundations/` or `docs/stack/`.
- `ARCHITECTURE.md` moved from `base/` to one version in `single/` and one in
  `monorepo/`, so the single app no longer links to monorepo docs.
- The rules of `docs/README.md` and the precedence of `docs/index.md` moved to
  `foundations/documentation.md`; the installer section left `docs/README.md`.
- The architecture mental model is now Feature Architecture Mental Model:
  `plugins/tc96/docs/architecture/mental-model.md` and
  `templates/base/docs/foundations/architecture-mental-model.md` are renamed
  `feature-architecture-mental-model.md`, with a `title`, a new description
  and every link updated.

### Removed

- Plugin 0.4.0: `plugins/tc96/docs/boards/` (1 file) and
  `plugins/tc96/docs/design-docs/` (2 files, defining `DD-CORE`). No skill,
  agent or hook cited `DD-CORE-*`.

### Fixed

- Plugin 0.23.1: a feature file is frozen at `Gate: pass`, not at the
  contract commit (`PLAN-10`, `delivery-plan` 1.2.0). A plan gate round
  rewords an example to meet `BDD-04` to `BDD-07` with no question to the
  person when it still checks the same thing; `fullstack-solo` follows it, and
  `build-judge` 1.2.0 flags a feature file changed after the test-first
  commit. Found by the dry run of `fullstack-solo` on `solo-complete-task`,
  where a past-tense fix asked by the gate went back to the person.
- `stack/typescript/cucumber.md` 1.0.1: `cucumber.mjs` reads
  `docs/specs/**/[!_]*.feature`, since `**/*.feature` ran `_template.feature`
  as one undefined example and failed every run.
- `bun test` at the repository root no longer runs the eval fixtures under
  `plugins/tc96/bench-evals/*/files/` and `plugins/tc96/bench-trigger/*/files/`,
  which import `zod` and run only in their sandbox: a root `bunfig.toml`
  ignores them, and the root `test` script passes with no test file left.
  The Stop hook `bun-verify.sh` stops blocking every session here with
  `TEST-08`.

## [0.2.0] - 2026-12-19

### Changed

- Marketplace renamed from `tc96-claude` to `tc96`; the plugin id is now
  `tc96@tc96`.

### Added

- `templates/AGENTS.md` and `templates/DOCS.md`.
- `templates/` split into `base/` (every project), `single/` and `monorepo/`
  (added on top for each kind of project, each with its own `AGENTS.md`) and
  `capability/` (one capability), with the docs
  templates of tc96-claude 0.9.0. `templates/DOCS.md` is now
  `templates/base/docs/README.md`, the index of that structure.
- `bin/new-project.sh` copies the templates into a project: single app by
  default, `--monorepo`, and `--capability=a,b` to add capabilities and list
  them in the catalog.
- `bin/validate.sh` checks that the docs index lists every template file.
- `tests/smoke.sh` installs the `single` and `monorepo` consumer projects
  and compares them with the trees committed in `tests/consumers/single/`
  and `tests/consumers/monorepo/`; `bin/validate.sh` runs
  it. `--plugin` also checks that `claude -p --plugin-dir plugins/tc96`
  loads the plugin in each consumer.

## [0.1.0] - 2026-12-19

### Added

- Marketplace `tc96-claude` with the empty `tc96` plugin (0.1.0).
- `home/` user scope, `machines/` overrides and `templates/` for new
  projects.
- `bin/install.sh`, `bin/doctor.sh` and `bin/validate.sh`.
- CI workflow that runs `bin/validate.sh`.
