---
title: Proposal — what Storybook owns in UI work, its accessibility and usability addons, and the checks of a project without it
kind: review
description: "Plan of the docs that say what Storybook is responsible for when a UI is built: the accessibility addon run as a test through the Vitest addon, the WCAG 2.2 rules axe leaves off by default, the usability tools (viewport, pseudo-states, toolbars and globals, plays for keyboard paths) and what none of them covers; and, for a project with no Storybook, how the same problems fail the build: bun lint with its jsx-a11y rules turned on, an axe check inside the Playwright end-to-end tests, and Lighthouse CI and its minScore as an option. Read before writing the Storybook stack guide, changing the A11Y foundation, or adding accessibility checks to a project without Storybook."
status: applied
rules: [KNOW, WRITE, A11Y, TEST, TOOL]
---

# Proposal: Storybook, accessibility and usability

## Contents

1. Goal
2. What exists today
3. What Storybook owns in UI work
4. Accessibility in Storybook
5. Usability in Storybook
6. A project without Storybook
7. Where each rule lives
8. Order of the work
9. Decisions
10. Acceptance criteria (the judge's checklist)
11. Sources

## 1. Goal

The harness has an accessibility target (`A11Y-*`, WCAG 2.2 AA) and a skill
that writes stories (`sb-writer`), but no doc that says what Storybook is
responsible for when a UI is built, which addons carry that responsibility,
and how they are set so a problem fails the build. A project with no
Storybook has nothing at all.

This proposal settles three things:

- what Storybook owns in UI work, and what it does not (§ 3);
- the accessibility and usability addons and the settings that make them a
  gate (§§ 4, 5);
- for a project with no Storybook, the libraries that flag the same problems
  and fail the build, layer by layer (§ 6).

Out of scope: visual regression (Chromatic or screenshots), performance
(`PERF-*`), writing stories (`sb-writer`).

## 2. What exists today

Read on 2026-12-21.

| Item | What it says | Source |
| --- | --- | --- |
| Accessibility foundation | WCAG 2.2 AA target; `A11Y-01` to `A11Y-09`; `A11Y-08`: automated checks on every component state in CI, plus a manual pass per page | `plugins/tc96/docs/foundations/accessibility.md:16-43` |
| Storybook map template | groups, registries, "Accessibility exceptions" table | `templates/base/docs/STORYBOOK.md` |
| `sb-writer` facts | Vitest addon, `parameters.a11y.test` at `'error'`, pseudo-states addon; each missing one is reported | `plugins/tc96/skills/sb-writer/references/project.md:60-63` |
| `sb-writer` story rules | every story passes the accessibility check; never lower the level or add an exception | `plugins/tc96/skills/sb-writer/references/story-rules.md:80-93` |
| Storybook stack guide | none | `plugins/tc96/docs/stack/` |
| Usability | no foundation, no rule prefix, no glossary entry | `plugins/tc96/docs/foundations/` |
| Checks without Storybook | none named in any doc or template | — |

tc96-ui, the reference Storybook project, read the same day:

| Item | Value | Source |
| --- | --- | --- |
| Version | Storybook `^11.0.1`, Vitest `^4.1.10` | `tc96-ui/apps/storybook/package.json` |
| Addons | `addon-docs`, `addon-a11y`, `addon-vitest`, `addon-mcp` | `tc96-ui/apps/storybook/.storybook/main.ts:9-18` |
| Accessibility level | `test: 'error'`, Base UI focus guards excluded | `tc96-ui/apps/storybook/.storybook/preview.ts` (`parameters.a11y`) |
| axe tags | not set: the default rule set runs | same file, no `options.runOnly` |
| Lint | `bun lint` with 3 `jsx-a11y/*` rules on | `tc96-ui/bunfig.toml:24-26` |

tc96-ui does not check the WCAG 2.2 rules: its preview sets no `runOnly`, and
with axe's default options `target-size` does not run (spike, § 4.2). Its
target is 2.2 AA, so 2.5.8 goes unchecked.

## 3. What Storybook owns in UI work

Storybook is the workbench where each component state is rendered alone,
with known data. Because every state exists as a story, every state can be
checked. That is the whole of its responsibility in this proposal.

| Storybook owns | Storybook does not own |
| --- | --- |
| one story per state a person reaches (the groups of `sb-writer`) | the flow across pages: end-to-end tests |
| the automated accessibility check of each story, as a test (§ 4) | the manual pass with a keyboard and a screen reader (`A11Y-08`) |
| keyboard and pointer paths inside one component, as a `play` | the routing, data and auth of the real app |
| looks per viewport, theme and pseudo-state (§ 5) | performance budgets (`PERF-*`) |
| the registry of accessibility exceptions (`A11Y-09`, `STORYBOOK.md`) | the page structure checks (landmarks, one `h1`, `lang`), which only exist on a page (§ 4.3) |

## 4. Accessibility in Storybook

### 4.1 The two addons that make it a gate

- **`@storybook/addon-a11y`** runs [axe-core](https://github.com/dequelabs/axe-core)
  on each story: a panel with Violations, Passes and Incomplete, a highlight
  on the failing element, and a toolbar that simulates vision impairments
  ([accessibility tests](https://storybook.js.org/docs/writing-tests/accessibility-testing)).
- **`@storybook/addon-vitest`** runs every story as a Vitest browser test in
  Playwright's Chromium. With it, the accessibility check becomes a test
  result, in the UI and in CI. `@storybook/test-runner` does not work with
  Storybook 11; the Vitest addon replaces it, and needs a Vite-based framework
  ([InfoQ on Storybook 11](https://www.infoq.com/news/2026/12/storybook-11-agent-skills/)).

`parameters.a11y.test` decides what a violation does
([accessibility tests](https://storybook.js.org/docs/writing-tests/accessibility-testing)):

| Value | Effect |
| --- | --- |
| `'off'` | no automated check; the panel still works by hand |
| `'todo'` | a warning in the UI; nothing at all in CI |
| `'error'` | a failing test in the UI, the CLI and CI |

Only `'error'` makes it a gate. `'todo'` is for a story on the exception
registry, never a project default.

### 4.2 The WCAG 2.2 rules are off by default

- Storybook's default rule set is WCAG 2.0 and 2.1 A and AA plus best
  practices, with the `region` rule off
  ([accessibility tests](https://storybook.js.org/docs/writing-tests/accessibility-testing)).
- axe's WCAG 2.2 rules, `target-size` (2.5.8) among them, "are disabled by
  default, until WCAG 2.2 is more widely adopted and required"
  ([rule descriptions](https://github.com/dequelabs/axe-core/blob/develop/doc/rule-descriptions.md)).
- `target-size` checks that a control is at least 24 px in each dimension, or
  spaced that far from its neighbors
  ([axe-core 4.5](https://www.deque.com/blog/axe-core-4-5-first-wcag-2-2-support-and-more/)).

Inference: a project whose target is WCAG 2.2 AA (`A11Y` § 1) sets the tags
itself, in `preview.*`:

```ts
parameters: {
  a11y: {
    test: 'error',
    options: {
      runOnly: ['wcag2a', 'wcag2aa', 'wcag21a', 'wcag21aa', 'wcag22aa', 'best-practice'],
    },
  },
},
```

Spike, 2026-12-21: axe-core 4.13.0 (the version tc96-ui resolves) on a page
with two 10 px buttons, in jsdom, one `axe.run` per option set:

```text
axe 4.13.0
target-size tags: cat.sensory-and-visual-cues,wcag22aa,wcag258
default options        -> not run
runOnly wcag2*,wcag21* -> not run
runOnly + wcag22aa     -> passes
rules target-size on   -> passes
```

`wcag22aa` in `runOnly` is enough to run `target-size`; no `config.rules`
entry is needed. It "passes" here only because jsdom has no layout; in a real
browser the two buttons fail. `@storybook/addon-a11y` 11.0.1 passes
`parameters.a11y.options` to `axe.run` and adds only its `region` rule off
(`dist/_browser-chunks/chunk-4HZDBHW4.js:41-60` in tc96-ui's install), so the
same `runOnly` works in a story.

### 4.3 What the story check cannot see

- axe finds "on average 57% of WCAG issues"
  ([axe-core README](https://github.com/dequelabs/axe-core)); the rest is the
  manual pass of `A11Y-08`.
- A story is a fragment. Page rules (`region`, `landmark-*`, `page-has-heading-one`,
  `html-has-lang`) are off or meaningless there; they belong to a check on a
  real page (§ 6, layer 2).
- A story with a closed popup checks only the closed state. `sb-writer`
  already has a `States` story per open state and requires no popup left
  open at the end of a `play` (`plays.md:28`).
- Results can differ from a real browser: the Vitest addon runs Chromium
  only.

### 4.4 Settings at three levels

`parameters.a11y` goes in `preview.*` (project), in `meta` (component) or in
a story. A narrower level wins. `context.exclude` takes an element out of the
check (tc96-ui does it for Base UI focus guards); `config.rules` turns one rule
off or on; `globals.a11y.manual: true` stops every automatic run. Every one
of these below the project level is an exception and has its row in
`STORYBOOK.md`, "Accessibility exceptions" (`A11Y-09`).

## 5. Usability in Storybook

Usability has no foundation in the harness. What tools exist, and the part
of usability each one covers:

| Need | Tool | Built in | Fails the build |
| --- | --- | --- | --- |
| a layout per screen width | Viewport (essentials) | yes | only through a story per viewport plus a `play` or a visual test |
| a look per theme or background | Backgrounds, Toolbars & globals | yes | through a story per theme, or a Vitest project per theme (tc96-ui) |
| sizes and spacing on screen | Measure & outline | yes | no: inspection |
| hover, focus-visible, active looks | [`storybook-addon-pseudo-states`](https://storybook.js.org/addons/storybook-addon-pseudo-states) | no | no by itself: it rewrites the stylesheet, does not apply browser default styles; the look is a story the a11y check then runs on |
| keyboard paths: Tab order, Escape, arrows, focus return | `play` with `userEvent.keyboard` and focus assertions | yes | yes, through the Vitest addon |
| target size (2.5.8) | axe `target-size` | yes, if turned on (§ 4.2) | yes |
| color-blind and low-vision reading | vision simulator of `addon-a11y` | yes | no: inspection |
| `prefers-reduced-motion`, forced colors, color scheme | none in essentials; a project global plus a decorator | no | through a story with the global set and a `play` |

Sources: [essentials](https://storybook.js.org/docs/essentials),
[accessibility tests](https://storybook.js.org/docs/writing-tests/accessibility-testing).

Inference: the part of usability that fails a build is the part written as
a `play`. Viewport, theme and pseudo-state are where a state is rendered;
the `play` and the axe check are what prove it. `A11Y-02` (keyboard) and
`A11Y-07` (reduced motion) already state what the `play` must prove.

## 6. A project without Storybook

The same problems, checked at layers from the cheapest to the widest. The
default a project adopts is layer 1 plus layer 2 (decision 3); layers 3 and
4 are options. Each row says what fails the build.

### Layer 1 (default): `bun lint` with the jsx-a11y rules turned on

`bun lint` (Bun 1.5.0) ships 36 `jsx_a11y/*` rules, the same names as
`eslint-plugin-jsx-a11y`, and every one is off by default (`bun lint --rules`;
`bun lint --explain jsx-a11y/alt-text`: "Off by default", run 2026-12-21).
tc96-ui turns on three (`tc96-ui/bunfig.toml:24-26`).

- The harness names the set to turn on, as `error`, in the guide; the
  consumer project turns it on in its own `bunfig.toml` `[lint.rules]` and
  fixes what it finds (decision 3).
- It fails the edit hook, the pre-commit and CI through the same `bun lint`
  script (`TOOL-02`); `--max-warnings` makes warnings fail too.
- A static rule sees the JSX, not the rendered page: the ESLint plugin's own
  README says it "only catches errors in static code" and pairs it with a
  rendered check ([eslint-plugin-jsx-a11y](https://github.com/jsx-eslint/eslint-plugin-jsx-a11y)).
  Layer 2 is that check.

Left for later (decision 5): Biome (37 rules in its `a11y` group, renamed,
[rule sources](https://biomejs.dev/linter/javascript/sources)), oxlint (the
same jsx-a11y port as Bun, [rules](https://oxc.rs/docs/guide/usage/linter/rules))
and the ESLint plugin itself (39 rules).

### Layer 2 (default): the end-to-end tests with Playwright and axe

An integration in the project's existing Playwright setup, not a new suite:
one fixture and one assertion that the end-to-end tests already reach.

- **`@axe-core/playwright`**: `new AxeBuilder({ page }).withTags([...]).analyze()`,
  then `expect(results.violations).toEqual([])`. Deque's package, versioned
  with axe-core ([Playwright accessibility testing](https://playwright.dev/docs/accessibility-testing)).
  Tags: the list of § 4.2, `wcag22aa` included, so `target-size` runs.
- **Where it lives**: a Playwright fixture (`makeAxeBuilder`) with the tags
  and the project's excludes, so every test builds the scan the same way,
  and a check after each page or state a test reaches (an open dialog, a
  form with errors). Playwright's guide shows the fixture form.
- **`toMatchAriaSnapshot`**: compares the accessibility tree (roles, names,
  states such as `expanded`, `invalid`, `pressed`) with a YAML template
  ([ARIA snapshots](https://playwright.dev/docs/aria-snapshots)). It fails
  when a name or a state changes, which axe cannot see: a button whose name
  became wrong but not empty.
- **Keyboard paths**: `page.keyboard` and `toBeFocused()` in the same tests
  (`A11Y-02`).
- This is also where page rules run (landmarks, one `h1`, `lang`), which a
  story or a component test cannot see (§ 4.3).

Playwright's own caveat: "automated testing cannot detect all types of WCAG
violations"; the manual pass of `A11Y-08` stays.

### Layer 3 (option): Lighthouse CI on built pages

[Lighthouse CI](https://github.com/GoogleChrome/lighthouse-ci) (`@lhci/cli`
v0.18.0, Lighthouse 13.9.0, released 2026-12-17) runs Lighthouse in Chrome on
a list of URLs and asserts on the results.

How `minScore` works
([configuration](https://github.com/GoogleChrome/lighthouse-ci/blob/main/docs/configuration.md)):

- `"categories:accessibility": ["error", { "minScore": 0.9 }]` asserts on
  the category score, from 0 to 1. `error` gives a non-zero exit; `warn`
  prints and keeps exit 0; `off` skips.
- With no options, an assertion uses `{ "aggregationMethod": "optimistic",
  "minScore": 1 }`. `collect` runs each URL 3 times by default; `optimistic`
  takes the best run, `pessimistic` the worst, `median` the middle one.
- An assertion on one audit uses its ID (`"color-contrast": "error"`) and
  fails on that audit alone, whatever the category score.
- `assertMatrix` with `matchingUrlPattern` sets different assertions per URL
  group (public pages strict, an admin area with a lower floor).
- `collect` reaches the pages by `url` with `startServerCommand`, or serves
  a static build with `staticDistDir`. `"settings": { "preset": "desktop" }`
  for desktop; mobile otherwise.

What else it asserts, in the same run
([configuration](https://github.com/GoogleChrome/lighthouse-ci/blob/main/docs/configuration.md),
[performance scoring](https://developer.chrome.com/docs/lighthouse/performance/performance-scoring)):

| Assertion | Form | Example |
| --- | --- | --- |
| a category score | `categories:<id>` with `minScore` | `performance`, `accessibility`, `best-practices`, `seo` |
| a metric | its audit ID with `maxNumericValue`, in ms | `"first-contentful-paint": ["warn", { "maxNumericValue": 4000 }]` |
| a pass or fail audit | its audit ID with `minScore` | `"color-contrast": "error"` |
| the number of items an audit finds | `maxLength` | `["warn", { "maxLength": 0 }]` |
| a resource budget | `resource-summary:<type>:size\|count` with `maxNumericValue`, size in bytes | `"resource-summary:font:count": ["warn", { "maxNumericValue": 1 }]` |

The performance score weighs Total Blocking Time 30%, Largest Contentful
Paint 25%, Cumulative Layout Shift 25%, First Contentful Paint 10% and Speed
Index 10% (Lighthouse 10 table, the latest the page shows). This is where
Lighthouse CI meets `PERF-*`; the performance guide is out of scope here.

What the score is
([accessibility scoring](https://developer.chrome.com/docs/lighthouse/accessibility/scoring)):

- "a weighted average of all accessibility audits", weighted by axe user
  impact; "each accessibility audit is pass or fail", with no partial credit.
  Manual and low-impact audits do not count.
- The audits link to axe 4.11 rules; `target-size` is not in the weighted
  table, and the docs say nothing on WCAG 2.2.

Inference: `minScore: 1` means every weighted axe audit passed on those URLs,
not WCAG 2.2 AA; and a floor below 1 lets a weighted failure through (a
missing button name weighs 10, a contrast failure 7). For a gate, an
assertion per audit at `error` says more than a floor. Lighthouse CI earns its
place where layer 2 does not reach: pages with no end-to-end test, and the
performance budgets of `PERF-*` in the same run.

### Not adopted by default

| Tool | Why not by default |
| --- | --- |
| `vitest-axe`, `jest-axe` (jsdom) | `color-contrast` does not work in jsdom ([axe-core README](https://github.com/dequelabs/axe-core)) and there is no layout, so `target-size` passes on anything (spike, § 4.2) |
| axe-core in Vitest browser mode | sound, but it is what the Storybook Vitest addon already gives; a project that wants it should add Storybook |
| [pa11y-ci](https://github.com/pa11y/pa11y-ci) | default runner HTML_CodeSniffer, WCAG 2.1; overlaps layer 2 |

## 7. Where each rule lives

By `KNOW` § 2 and `KNOW-14`:

| Content | Home | Kind |
| --- | --- | --- |
| Which layers check accessibility, the WCAG 2.2 tags on, page checks vs component checks | `plugins/tc96/docs/foundations/accessibility.md`, new rules `A11Y-10` and on, minor bump | foundation |
| Usability: keyboard paths, target size, reduced motion, states per viewport | the same foundation, as `A11Y` rules (decision 1) | foundation |
| What Storybook owns (§ 3), version line, addons and their setup, commands, where the API is | `plugins/tc96/docs/stack/typescript/storybook.md` | stack guide |
| The checks of a project without Storybook (§ 6): the `bun lint` rule set, the Playwright fixture, Lighthouse CI as an option | `plugins/tc96/docs/stack/a11y-checks.md` (decision 2) | stack guide |
| How a story is written and proved | `sb-writer` references, as today | skill |
| Where a project checks each, its exceptions | `TESTING.md`, `STORYBOOK.md` of the project | map |

`KNOW-14` allows a stack guide only for a tool no skill applies. The Storybook
guide holds setup and responsibility; the story rules stay in `sb-writer`,
and the guide links to them instead of restating them (`KNOW-01`).

## 8. Order of the work

1. **Spike**: done (§ 4.2). `wcag22aa` in `runOnly` runs `target-size`.
2. **tc96-ui issue** ([gblsmlo/tc96-ui#892](https://github.com/gblsmlo/tc96-ui/issues/892)): turn on `wcag22aa` in `preview.ts` and fix or register
   what fails (decision 4).
3. **Foundation**: `A11Y` 1.1.0 with the new rules, usability among them, and
   its History entry. Done: `A11Y-10` to `A11Y-16`, §§ 3 and 4.
4. **Stack guide** `stack/typescript/storybook.md`, added to
   `templates/base/knowledge.txt`, to `plugins/tc96/docs/README.md` § 6 and to
   `templates/base/docs/stack/README.md`. Done.
5. **Stack guide** `stack/a11y-checks.md`, same registration. It spans
   three tools, as `stack/test-scope.md` does, since decision 2 reads the
   layers together. Done, with the 36 `bun lint` rules checked on a sample.
6. **`sb-writer`**: one new fact row, "axe tags include `wcag22aa`", citing
   the new `A11Y` rule. Done, with note 4 of `project.md`.
7. `tests/smoke.sh --update`, `tests/audit.sh --update`, plugin version and
   `CHANGELOG.md` in the same commit (`README.md`, "Plugin").

## 9. Decisions

Taken by the owner on 2026-12-21.

1. **Usability** is part of the foundations, as rules in `A11Y`: every
   usability item in § 5 that fails a build maps to a WCAG criterion (2.1.1,
   2.4.7, 2.5.8 at AA; reduced motion is 2.3.3, AAA, already required by
   `A11Y-07`).
2. **One guide for a project without Storybook**, `stack/a11y-checks.md`,
   with the Playwright check as an integration in the existing end-to-end
   setup, and Lighthouse CI described in depth as an option.
3. **Default for a project without Storybook**: the `bun lint` jsx-a11y rules
   turned on, which the consumer project turns on and fixes itself, plus the
   Playwright and axe check of layer 2.
4. **tc96-ui**: an issue to turn on `wcag22aa`.
5. **Biome** is left for later; the guide covers `bun lint` only.

## 10. Acceptance criteria (the judge's checklist)

- [x] The spike reports the setting that turns `target-size` on, with the
      command and its output (§ 4.2).
- [x] `accessibility.md` states the WCAG 2.2 tags, the usability rules and
      which layer checks page rules, each on a line with an ID; version and
      History updated.
- [x] `stack/typescript/storybook.md` has the frontmatter of `WRITE` § 2
      (`docs`, `mcp`) and the sections of the other stack guides, and restates
      no rule of `sb-writer`.
- [x] `stack/a11y-checks.md` names the `bun lint` rules to turn on, the
      Playwright fixture with its tags, and the Lighthouse CI assertions, each
      with the setting that fails the build and a source.
- [x] Every new doc is listed in `knowledge.txt`, the docs index § 6 and the
      stack README; `bin/validate.sh` passes.
- [x] `tests/smoke.sh` and `tests/audit.sh` pass after `--update`; plugin
      version and `CHANGELOG.md` change together.
- [x] Every external claim links its source; each version is a release.

## 11. Sources

- Storybook: [accessibility tests](https://storybook.js.org/docs/writing-tests/accessibility-testing),
  [essentials](https://storybook.js.org/docs/essentials),
  [testing in CI](https://storybook.js.org/docs/writing-tests/in-ci),
  [pseudo-states addon](https://storybook.js.org/addons/storybook-addon-pseudo-states),
  [releases](https://github.com/storybookjs/storybook/releases),
  [InfoQ on Storybook 11](https://www.infoq.com/news/2026/12/storybook-11-agent-skills/).
- axe-core: [README](https://github.com/dequelabs/axe-core),
  [rule descriptions](https://github.com/dequelabs/axe-core/blob/develop/doc/rule-descriptions.md),
  [axe-core 4.5 and WCAG 2.2](https://www.deque.com/blog/axe-core-4-5-first-wcag-2-2-support-and-more/).
- Lint: `bun lint --rules` (Bun 1.5.0, run 2026-12-21),
  [oxlint rules](https://oxc.rs/docs/guide/usage/linter/rules),
  [Biome rule sources](https://biomejs.dev/linter/javascript/sources),
  [eslint-plugin-jsx-a11y](https://github.com/jsx-eslint/eslint-plugin-jsx-a11y).
- Tests: [vitest-axe](https://www.npmjs.com/package/vitest-axe),
  [jest-axe](https://www.npmjs.com/package/jest-axe),
  [Playwright accessibility testing](https://playwright.dev/docs/accessibility-testing),
  [Playwright ARIA snapshots](https://playwright.dev/docs/aria-snapshots).
- Page scans: [pa11y-ci](https://github.com/pa11y/pa11y-ci),
  [Lighthouse CI](https://github.com/GoogleChrome/lighthouse-ci),
  [its configuration](https://github.com/GoogleChrome/lighthouse-ci/blob/main/docs/configuration.md),
  [its releases](https://github.com/GoogleChrome/lighthouse-ci/releases),
  [Lighthouse accessibility scoring](https://developer.chrome.com/docs/lighthouse/accessibility/scoring).
- tc96-ui `apps/storybook/.storybook/main.ts`, `preview.ts`, `package.json`
  and `bunfig.toml`, read 2026-12-21.
