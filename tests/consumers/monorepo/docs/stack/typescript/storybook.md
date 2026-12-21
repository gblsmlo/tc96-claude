---
title: Storybook
kind: guide
version: 1.0.0
description: "What Storybook is, what it owns when a UI is built (each component state rendered alone and checked) and what it does not, which version this guide targets, how its accessibility and usability addons are set so a violation fails the build (addon-a11y with the WCAG 2.2 tags, addon-vitest, pseudo-states, viewport and globals), the commands, where its API is and where its rules are. Read before adding Storybook to a project, configuring its accessibility check, or deciding what a story proves."
origin: tc96-claude
local-changes: []
rules: [A11Y, TEST]
aliases:
  - storybook
  - stories
  - "@storybook/addon-a11y"
  - "@storybook/addon-vitest"
docs: https://storybook.js.org/docs
mcp: "@storybook/addon-mcp, served by the dev server at /mcp; not configured in this plugin"
---

# Storybook

## Contents

1. Definition
2. Responsibility
3. Version line
4. Setup
5. Accessibility check
6. Usability tools
7. Commands
8. Where to look up the API
9. Where its rules are
10. Sources

## 1. Definition

Storybook is a workshop that renders each UI component alone, one story per
state, with the data and context each state needs. With
`@storybook/addon-vitest` every story is also a Vitest browser test: it
renders, runs its `play` function, then runs the accessibility check of
`@storybook/addon-a11y`, which is axe-core.

## 2. Responsibility

What Storybook owns in a project:

- One story per state a person reaches, so every state can be checked.
- The component layer of [accessibility.md § 4](../../foundations/accessibility.md#4-checks-by-layer):
  the automated check of every story in a real browser (`A11Y-08`,
  `A11Y-10`, `A11Y-11`).
- Keyboard and pointer paths inside one component, as a `play` (`A11Y-13`).
- Looks per viewport, theme and pseudo-state (§ 6).
- The registry of accessibility exceptions, in the project's `STORYBOOK.md`
  (`A11Y-09`).

What Storybook does not own:

- Flows across pages and the page rules of `A11Y-15`: the end-to-end tests
  ([a11y-checks.md](../a11y-checks.md), layer 2).
- The manual pass with a keyboard and a screen reader (`A11Y-08`).
- The routing, data and auth of the real app.
- Performance budgets (`PERF-*`).

## 3. Version line

Written for Storybook 11 (checked on tc96-ui with `storybook`,
`@storybook/addon-a11y` and `@storybook/addon-vitest` 11.0.1, Vitest 4.1 and
axe-core 4.13.0, 2026-12-21).

- `@storybook/test-runner` does not work with Storybook 11; stories run as
  tests only through `@storybook/addon-vitest`, which needs a Vite-based
  framework.
- The Vitest addon runs Playwright's Chromium only; a result can differ in
  another browser.
- `addon-a11y` turns the axe `region` rule off and passes
  `parameters.a11y.options` to `axe.run` unchanged, so `runOnly` reaches axe
  as written.

## 4. Setup

```bash
npx storybook add @storybook/addon-a11y
npx storybook add @storybook/addon-vitest
```

The Vitest config runs the stories as a browser project. One project per
theme makes every story run in each theme, which a single project with the
theme as a toolbar global does not:

```ts
const storybookProject = (name: string, initialGlobals: Record<string, unknown>) => ({
  extends: true,
  plugins: [storybookTest({ configDir: path.join(dirname, '.storybook'), initialGlobals })],
  test: {
    name,
    browser: { enabled: true, headless: true, provider: playwright(), instances: [{ browser: 'chromium' }] },
  },
})

export default defineConfig({
  test: {
    maxWorkers: 2,
    projects: [storybookProject('storybook', { theme: 'light' }), storybookProject('storybook-dark', { theme: 'dark' })],
  },
})
```

## 5. Accessibility check

`parameters.a11y` in `.storybook/preview.*`, for the whole project:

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

| Setting | Values | Effect |
| --- | --- | --- |
| `test` | `'off'` | no automated check; the panel still works by hand |
| | `'todo'` | a warning in the UI and nothing at all in CI: an exception under `A11Y-16` |
| | `'error'` | a failing test in the UI, the CLI and CI |
| `options.runOnly` | axe tags | with no `runOnly`, axe runs its default set, WCAG 2.0 and 2.1 plus best practices, and skips `target-size` (`A11Y-10`, `A11Y-12`) |
| `context.exclude` | selectors | takes elements out of the check: an exception row |
| `config.rules` | `[{ id, enabled }]` | turns one rule off or on: an exception row when off |
| `globals.a11y.manual` | `true` | no automatic run, in the UI or in Vitest: an exception row |

`wcag22aa` in `runOnly` is enough to run `target-size`; checked on axe-core
4.13.0 with one `axe.run` per option set:

```text
default options        -> not run
runOnly wcag2*,wcag21* -> not run
runOnly + wcag22aa     -> passes
```

`parameters.a11y` set on a `meta` or a story narrows the project setting for
that component or story; below the project level each setting that removes a
check is a row of the project's `STORYBOOK.md`, "Accessibility exceptions".

What a story check does not see: page rules (`A11Y-15`), since a story is a
fragment; a popup the story leaves closed, which needs its own story; and
what no automated engine finds: axe finds "on average 57% of WCAG issues"
by its own count, and the rest is the manual pass of `A11Y-08`.

## 6. Usability tools

| Need | Tool | Built in | Fails the build |
| --- | --- | --- | --- |
| reflow at 320 CSS pixels (`A11Y-14`) | Viewport | yes | through a story at that viewport, whose axe check and `play` run |
| a look per theme | Toolbars and globals; a Vitest project per theme (§ 4) | yes | yes, the check runs per theme |
| keyboard paths (`A11Y-13`) | `play` with `userEvent.keyboard` and focus assertions | yes | yes |
| target size (`A11Y-12`) | axe `target-size`, with `wcag22aa` | yes | yes |
| hover, focus-visible, active looks | [`storybook-addon-pseudo-states`](https://storybook.js.org/addons/storybook-addon-pseudo-states) | no | through the story it renders; it rewrites the stylesheet and does not apply the browser's default styles |
| sizes and spacing on screen | Measure and outline | yes | no: inspection |
| low vision and color blindness | the vision simulator of `addon-a11y` | yes | no: inspection |
| reduced motion, forced colors (`A11Y-07`) | none built in: a project global and a decorator that sets the media feature | no | through a story with the global set and a `play` |

## 7. Commands

From the Storybook workspace:

| Runs | Command |
| --- | --- |
| the workshop, with the MCP server at `/mcp` | `storybook dev -p 6006` |
| every story as a test, every theme project | `vitest run` |
| one theme project | `vitest run --project storybook` |
| the stories of one folder | `vitest run --project storybook <folder>` |
| the static build | `storybook build` |

## 8. Where to look up the API

- [Accessibility tests](https://storybook.js.org/docs/writing-tests/accessibility-testing):
  `parameters.a11y`, the panel, the vision simulator, CI.
- [Testing in CI](https://storybook.js.org/docs/writing-tests/in-ci): the
  Vitest addon in a pipeline.
- [Essentials](https://storybook.js.org/docs/essentials): viewport,
  backgrounds, measure and outline, toolbars and globals.
- [axe-core rule descriptions](https://github.com/dequelabs/axe-core/blob/develop/doc/rule-descriptions.md):
  every rule and its tags.
- MCP: `@storybook/addon-mcp` serves the project's components and stories to
  an agent from the dev server, at `/mcp` by default. This plugin configures
  no server for it.

## 9. Where its rules are

What every check must cover and when it fails: [accessibility.md](../../foundations/accessibility.md),
`A11Y-*`. The levels a test reaches: [testing.md](../../foundations/testing.md),
`TEST-*`. How a story is written, grouped and proved: the skill `sb-writer`,
which applies this tool. This guide holds no rule.

## 10. Sources

- Storybook docs: [accessibility tests](https://storybook.js.org/docs/writing-tests/accessibility-testing),
  [essentials](https://storybook.js.org/docs/essentials),
  [pseudo-states addon](https://storybook.js.org/addons/storybook-addon-pseudo-states),
  [releases](https://github.com/storybookjs/storybook/releases).
- [InfoQ on Storybook 11](https://www.infoq.com/news/2026/12/storybook-11-agent-skills/):
  the test runner replaced by the Vitest addon.
- [axe-core README](https://github.com/dequelabs/axe-core) and
  [rule descriptions](https://github.com/dequelabs/axe-core/blob/develop/doc/rule-descriptions.md).
- Checked on 2026-12-21 on tc96-ui: `.storybook/main.ts`, `preview.ts`,
  `vitest.config.ts`, the `addon-a11y` 11.0.1 runner and the `addon-mcp`
  README; the `runOnly` result of § 5 from axe-core 4.13.0 run directly.
