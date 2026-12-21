---
title: Accessibility checks without Storybook
kind: guide
version: 1.0.0
description: "How a project with no Storybook meets the accessibility checks of A11Y: bun lint with its 36 jsx-a11y rules turned on, an axe check inside the Playwright end-to-end tests (a fixture with the WCAG 2.2 tags, ARIA snapshots, keyboard paths), and Lighthouse CI as an option, with what each minScore and assertion means. Says which setting fails the build at each layer and which tools are left out and why. Read before adding accessibility checks to a project without Storybook, or wiring Lighthouse CI."
origin: tc96-claude
local-changes: []
rules: [A11Y, TOOL, TEST]
aliases:
  - a11y checks
  - "@axe-core/playwright"
  - Lighthouse CI
  - lhci
  - jsx-a11y
docs:
  - https://bun.com/docs/lint
  - https://playwright.dev/docs/accessibility-testing
  - https://github.com/GoogleChrome/lighthouse-ci/blob/main/docs/configuration.md
mcp: none
---

# Accessibility checks without Storybook

## Contents

1. Definition
2. Responsibility
3. Version line
4. Layer 1: bun lint
5. Layer 2: the end-to-end tests with axe
6. Layer 3, an option: Lighthouse CI
7. Tools left out
8. Commands
9. Where its rules are
10. Sources

## 1. Definition

The checks a project with no component workshop runs to meet
[accessibility.md](../foundations/accessibility.md): the static layer in
`bun lint`, and the component and page layers together inside the
end-to-end tests, where each state a test reaches is rendered in a real
browser. A project with Storybook runs the component layer there instead
([typescript/storybook.md](typescript/storybook.md)) and keeps layers 1 and 2
of this guide for its pages.

## 2. Responsibility

What these checks own:

- The static layer: markup a rule can read in the source (§ 4).
- The rendered check of every page and state the end-to-end tests reach, the
  page rules of `A11Y-15` included (§ 5).
- Keyboard paths of each flow (`A11Y-13`) and reflow at 320 CSS pixels
  (`A11Y-14`), as end-to-end tests.

What they do not own:

- The manual pass with a keyboard and a screen reader (`A11Y-08`).
- A state no end-to-end test reaches: it is not checked until a test reaches
  it. The project's `TESTING.md` lists those states.
- Performance budgets, though Lighthouse CI can assert them in the same run
  (§ 6).

Default for a project: layers 1 and 2. Layer 3 is added for pages no
end-to-end test reaches.

## 3. Version line

Written for Bun 1.5.0, axe-core 4.13 and `@lhci/cli` 0.18.0 with Lighthouse
13.9.0 (checked 2026-12-21).

- `bun lint` ships 36 `jsx-a11y/*` rules, every one off by default. The
  glob `"jsx-a11y/*"` in `[lint.rules]` accepts only `"off"`:
  `error: "jsx-a11y/*" can only be "off"`. Each rule is turned on by name.
- axe-core leaves its WCAG 2.2 rules off by default; `wcag22aa` in the tags
  turns them on (`A11Y-10`).
- In Lighthouse 13 the accessibility audits link to axe 4.11 rules, and
  `target-size` is not one of the scored audits.

## 4. Layer 1: bun lint

The consumer project turns the rules on in its own `bunfig.toml` and fixes
what they find; the edit hook, the pre-commit and CI then run them through
the same `bun lint` script (`TOOL-02`). Every rule at `error`:

```toml
[lint.rules]
"jsx-a11y/alt-text" = "error"
"jsx-a11y/anchor-ambiguous-text" = "error"
"jsx-a11y/anchor-has-content" = "error"
"jsx-a11y/anchor-is-valid" = "error"
"jsx-a11y/aria-activedescendant-has-tabindex" = "error"
"jsx-a11y/aria-props" = "error"
"jsx-a11y/aria-proptypes" = "error"
"jsx-a11y/aria-role" = "error"
"jsx-a11y/aria-unsupported-elements" = "error"
"jsx-a11y/autocomplete-valid" = "error"
"jsx-a11y/click-events-have-key-events" = "error"
"jsx-a11y/control-has-associated-label" = "error"
"jsx-a11y/heading-has-content" = "error"
"jsx-a11y/html-has-lang" = "error"
"jsx-a11y/iframe-has-title" = "error"
"jsx-a11y/img-redundant-alt" = "error"
"jsx-a11y/interactive-supports-focus" = "error"
"jsx-a11y/label-has-associated-control" = "error"
"jsx-a11y/lang" = "error"
"jsx-a11y/media-has-caption" = "error"
"jsx-a11y/mouse-events-have-key-events" = "error"
"jsx-a11y/no-access-key" = "error"
"jsx-a11y/no-aria-hidden-on-focusable" = "error"
"jsx-a11y/no-autofocus" = "error"
"jsx-a11y/no-distracting-elements" = "error"
"jsx-a11y/no-interactive-element-to-noninteractive-role" = "error"
"jsx-a11y/no-noninteractive-element-interactions" = "error"
"jsx-a11y/no-noninteractive-element-to-interactive-role" = "error"
"jsx-a11y/no-noninteractive-tabindex" = "error"
"jsx-a11y/no-redundant-roles" = "error"
"jsx-a11y/no-static-element-interactions" = "error"
"jsx-a11y/prefer-tag-over-role" = "error"
"jsx-a11y/role-has-required-aria-props" = "error"
"jsx-a11y/role-supports-aria-props" = "error"
"jsx-a11y/scope" = "error"
"jsx-a11y/tabindex-no-positive" = "error"
```

A rule turned off, or set to `warn`, is an exception row in `TESTING.md`
(`A11Y-09`, `A11Y-16`). The list is the output of `bun lint --rules`; a
newer Bun may add rules, so the list is checked again when Bun is upgraded.

Checked on a sample with a `<div onClick>`, an `<img>` with no `alt`, an
`<a href="#">click here</a>` and an `<input autoFocus>`: `bun lint` ended with
exit 1 and reported `click-events-have-key-events`,
`no-static-element-interactions`, `alt-text`, `anchor-ambiguous-text`,
`anchor-is-valid` and `no-autofocus`.

A static rule sees the JSX, not what the browser renders; it never stands
alone ([accessibility.md § 4](../foundations/accessibility.md#4-checks-by-layer)).

## 5. Layer 2: the end-to-end tests with axe

An integration in the project's existing Playwright setup, not a new suite.

```bash
bun add --dev --exact @axe-core/playwright
```

A fixture builds every scan the same way, with the tags of `A11Y-10` and the
project's excludes:

```ts
import AxeBuilder from '@axe-core/playwright'
import { test as base } from '@playwright/test'

const tags = ['wcag2a', 'wcag2aa', 'wcag21a', 'wcag21aa', 'wcag22aa', 'best-practice']

export const test = base.extend<{ makeAxeBuilder: () => AxeBuilder }>({
  makeAxeBuilder: async ({ page }, use) => {
    await use(() => new AxeBuilder({ page }).withTags(tags))
  },
})
```

Each test checks every state it reaches, an open dialog or a form with its
errors as much as the page on load:

```ts
test('checkout form errors', async ({ page, makeAxeBuilder }) => {
  await page.goto('/checkout')
  await page.getByRole('button', { name: 'Pay' }).click()
  const results = await makeAxeBuilder().analyze()
  expect(results.violations).toEqual([])
})
```

In the same tests:

| Checks | With | Rule |
| --- | --- | --- |
| roles, names and states (`expanded`, `invalid`, `pressed`) of a region | `await expect(locator).toMatchAriaSnapshot(yaml)` | `A11Y-03`, `A11Y-06` |
| a keyboard path | `page.keyboard.press('Tab')`, `expect(locator).toBeFocused()` | `A11Y-13` |
| reflow | `page.setViewportSize({ width: 320, height: 800 })`, then the scan and a check that the page has no horizontal scroll | `A11Y-14` |

An ARIA snapshot fails when a name or a state changes, which axe does not see:
a button whose name became wrong but not empty.

## 6. Layer 3, an option: Lighthouse CI

Lighthouse CI runs Lighthouse in Chrome on a list of URLs, 3 runs per URL by
default, and asserts on the results. It is added for pages no end-to-end test
reaches.

```bash
bun add --dev --exact @lhci/cli
```

`lighthouserc.json`:

```json
{
  "ci": {
    "collect": {
      "startServerCommand": "bun run start",
      "url": ["http://localhost:3000/", "http://localhost:3000/pricing"]
    },
    "assert": {
      "assertions": {
        "categories:accessibility": ["error", { "minScore": 1 }],
        "color-contrast": "error",
        "button-name": "error",
        "label": "error"
      }
    }
  }
}
```

What each assertion means:

| Assertion | Fails when | Note |
| --- | --- | --- |
| `categories:<id>` with `minScore` | the category score, 0 to 1, is below it | `accessibility`, `performance`, `best-practices`, `seo` |
| an audit ID with `minScore` | that audit fails, whatever the category score | pass or fail audits: `color-contrast`, `button-name` |
| an audit ID with `maxNumericValue` | the measured value is above it, in ms | metrics: `first-contentful-paint` |
| an audit ID with `maxLength` | the audit finds more items than that | `["error", { "maxLength": 0 }]` |
| `resource-summary:<type>:size\|count` | the page loads more bytes or files of that type | size in bytes |

- Levels: `error` gives a non-zero exit, `warn` prints and keeps exit 0,
  `off` skips. With no options an assertion is
  `{ "aggregationMethod": "optimistic", "minScore": 1 }`: the best of the
  runs must be perfect. `pessimistic` takes the worst run, `median` the
  middle one.
- `assertMatrix` with `matchingUrlPattern` gives a group of URLs its own
  assertions.
- Presets: `lighthouse:recommended` asserts a perfect score on every audit
  outside performance; `lighthouse:all` on every audit.

How the accessibility score is made: "a weighted average of all
accessibility audits", weighted by axe's user impact; "each accessibility
audit is pass or fail", with no partial credit, and manual audits do not
count. A floor below 1 lets a weighted failure through: a missing button
name weighs 10, a contrast failure 7. `minScore` below 1 is an exception
under `A11Y-16`; an assertion per audit at `error` is the gate.

`minScore: 1` means every scored axe audit passed on those URLs, not WCAG 2.2
AA: `target-size` is not scored (`A11Y-12` stays with layer 2).

The performance score in the same run weighs Total Blocking Time 30%,
Largest Contentful Paint 25%, Cumulative Layout Shift 25%, First Contentful
Paint 10% and Speed Index 10% (Lighthouse 10 table, the latest the scoring
page shows); its budgets are `PERF-*`.

## 7. Tools left out

| Tool | Why it is not a default |
| --- | --- |
| `vitest-axe`, `jest-axe` | run in jsdom: no layout, so no contrast and no target size (`A11Y-11`) |
| axe-core in Vitest browser mode | a rendered check of components is what Storybook's Vitest addon gives; a project that needs it adds Storybook |
| pa11y-ci | its default runner, HTML_CodeSniffer, checks WCAG 2.1; it overlaps layer 2 |
| Biome, oxlint, `eslint-plugin-jsx-a11y` | the same jsx-a11y rules; a project already on one keeps it (`TOOL` § 3) |

## 8. Commands

| Runs | Command |
| --- | --- |
| the static layer on the whole project | `bun lint` |
| the static layer on the changed files | `bun lint --changed` |
| one rule explained | `bun lint --explain jsx-a11y/<rule>` |
| every jsx-a11y rule the installed Bun has | `bun lint --rules \| grep '^jsx_a11y/'` |
| the end-to-end tests of one file | `bunx playwright test <file>` |
| Lighthouse CI: collect, assert and upload | `bunx lhci autorun` |

## 9. Where its rules are

What every check must cover and when it fails: [accessibility.md](../foundations/accessibility.md),
`A11Y-*`. Where lint runs: [tooling.md](../foundations/tooling.md), `TOOL-*`.
The levels a test reaches: [testing.md](../foundations/testing.md), `TEST-*`.
This guide holds no rule.

## 10. Sources

- `bun lint --rules`, `bun lint --explain` and the sample of § 4, run on Bun
  1.5.0, 2026-12-21; [bun lint docs](https://bun.com/docs/lint).
- [Playwright accessibility testing](https://playwright.dev/docs/accessibility-testing)
  and [ARIA snapshots](https://playwright.dev/docs/aria-snapshots).
- [axe-core README](https://github.com/dequelabs/axe-core) and
  [rule descriptions](https://github.com/dequelabs/axe-core/blob/develop/doc/rule-descriptions.md).
- Lighthouse CI: [configuration](https://github.com/GoogleChrome/lighthouse-ci/blob/main/docs/configuration.md),
  [releases](https://github.com/GoogleChrome/lighthouse-ci/releases);
  Lighthouse [accessibility scoring](https://developer.chrome.com/docs/lighthouse/accessibility/scoring)
  and [performance scoring](https://developer.chrome.com/docs/lighthouse/performance/performance-scoring).
- [pa11y-ci](https://github.com/pa11y/pa11y-ci),
  [vitest-axe](https://www.npmjs.com/package/vitest-axe),
  [eslint-plugin-jsx-a11y](https://github.com/jsx-eslint/eslint-plugin-jsx-a11y).
