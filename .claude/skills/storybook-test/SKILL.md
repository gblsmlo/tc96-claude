---
name: storybook-test
description: Use when a component's stories must prove something — "write the play function", "add interaction tests to the Behavior stories", "does the click really call the handler", "add visual regression for this component", "mock the API in this story", "this story needs MSW handlers". Writes the `play` of each Behavior story with assertions that can fail, pictures of the Layouts, Usages and look-value stories with the project's visual tool, and network handlers for stories that fetch; proves each play fails when the component breaks, runs only the component's stories in one theme project and reports counts, citing `SB-TEST-*`, `SB-MOCK-*` and `TEST-SCOPE-*` IDs. Not for which stories exist, their page or name (storybook-write), the level and cases of a rule (test-fundamentals), setting up scoped runs (test-scope), or configuring Storybook (no skill yet).
tags:
  - skill
  - storybook
  - testing
---

# storybook-test

Make the stories prove something. A story that only renders catches almost nothing.

Three parts: interactions (a `play` that does what a user does), visual comparison (a picture of each story that shows a look) and network mocks (a handler for every request a story makes). It works on story files that already exist; which story exists, on which page and with which name is `storybook-write`'s decision, and which cases a guarantee needs is `test-fundamentals`'.

## When to use

| Situation | Go to |
| --- | --- |
| which stories the component has, their page (API Reference, Playground, Layouts, Behavior, Usages) and their names | `storybook-write` |
| the level of a test and the cases a rule needs (boundaries, invalid classes, invalid transitions) | `test-fundamentals` |
| a scope map, a watch, which folders run together | `test-scope` |
| configuring the project, the Vitest projects, the preview | no skill yet: [Storybook - Configuração e Builder](../../referencias/storybook-configuracao-e-builder.md) |
| a journey across pages with a real server | `playwright-build` |

## Before you use any API

The Storybook, Vitest and MSW APIs change between versions. Confirm each import, option and signature below in the installed version before you use it. If the installed version differs, trust it and say so in the report.

Read `node_modules/storybook`, `node_modules/msw-storybook-addon/README.md`, `node_modules/@vitest/browser` and the official docs of each tool. In a monorepo, start from the Storybook app's own `node_modules`. Some package managers keep a package only in their store folder (`node_modules/.bun/`, `node_modules/.pnpm/`): search there when the direct path is missing.

The examples were checked on Storybook 10.6.1, Vitest 4.1.11 (browser mode, Playwright) and msw-storybook-addon 3.0.3.

## Steps

1. Read the component's story files (`behavior.stories.tsx`, `layouts.stories.tsx`, `usages.stories.tsx`, `<component>-layouts.tsx`) and the component source. A component still in one `<component>.stories.tsx` keeps its file; moving it to the five pages is `storybook-write`'s.
2. Read the project:
   - `.storybook/preview.*`: loaders, MSW setup, themes, `parameters.a11y.test`.
   - The Vitest config: which projects exist, which themes they run.
   - `package.json`: which visual tool is installed.
   - The project guide: the scoped test command.
3. Decide, story by story, what gets a `play`, what gets a picture and what needs a mock:
   - `play`: each Behavior story (its guarantee is its name). A Usages story or the API Reference `Anatomy` keeps the play `storybook-write` gave it.
   - Picture: see "Which stories get a picture".
   - Mock: only what fetches. A component that takes its data by props needs none; say so in the report.
   - A guarantee with no Behavior story: report it for `storybook-write`; do not add the story yourself.
4. Write.
5. Prove each new play can fail (see "Proof that a play can fail").
6. Before you run anything:
   - Check that no other test run or Storybook server is active (`ps aux | grep -E "vitest|storybook"`). One heavy run at a time.
   - End every path filter in `/`: Vitest matches by substring, so `src/patterns/collection` also runs `collection-toolbar/` (`TEST-SCOPE-02`).
   - List what the filter selects: `bunx vitest list --project=<theme project> <path>/`. It starts the browser, so it counts as a heavy run.
   - Never run with an empty filter (`TEST-SCOPE-03`).
7. Run only the component's stories, in **one** theme project, with at most two workers (`TEST-SCOPE-04`). Say which theme ran; the theme matrix and the full story set are CI's. Report the counts.

With `@storybook/addon-vitest`, every story is a test: it renders, runs its `play`, and the accessibility check runs after it. `bun test` never runs stories (`SB-TEST-05`). A scoped run in one real project:

```sh
bunx vitest run --project=storybook --maxWorkers=2 src/primitives/button/
# Test Files  1 passed (1)
#      Tests  5 passed (5)   (about 18 s)
```

Your command may differ: use the one in the project guide, or `test-scope`'s `test:scope` when the project has one.

## Interactions (`play`)

`play` is a field of a story. It receives `canvas` (Testing Library queries scoped to the story), `userEvent` (already set up), `args`, `step` and `mount`. Import `expect` and `fn` from `storybook/test`; `within`, `waitFor` and `screen` come from the same module.

A `play` proves what a user would notice: a click calls the handler, a key activates, typing changes the value, disabled and loading block the action, focus lands where it should, something opens and closes. It does not prove looks (that is the picture), and it does not re-check the accessibility rules (that check runs by itself after the `play`; it breaks CI only with `parameters.a11y.test: 'error'`, `SB-TEST-04`).

### Rules

| ID | Rule |
| --- | --- |
| `SB-TEST-01` | Await every `expect` and every `userEvent` call. An unawaited `expect` passes without checking anything. |
| `SB-TEST-02` | Code that must run before the render (a mock's data, a spy) destructures `mount` and calls it. |
| `SB-TEST-03` | A callback prop is `fn()` in `args`; the assertion reads `args.onX` with `toHaveBeenCalledOnce()` or `not.toHaveBeenCalled()`. A spy created inside the `play` was never passed to the component. |
| `SB-TEST-06` | Find elements by role and accessible name, or by label. Never by class, test id or DOM position. A form control the story gives no label: add the label to the story and say so; never fall back to the placeholder. |
| `SB-TEST-07` | State a `beforeEach` sets is restored in its cleanup. `fn()` is reset by Storybook. |
| `SB-TEST-08` | User actions go through `userEvent`, never `fireEvent` or a direct `.click()`. |
| `SB-TEST-09` | Assert only what the user observes and what the component calls out: never a hook's state, an internal prop or a class name. |
| `SB-TEST-10` | In a story that waits on anything asynchronous (MSW, a query, a loader), the first query is `findBy…`. |

The rule text and its reasoning are in [Storybook - Testes e Interações](../../referencias/storybook-testes-e-interacoes.md) § 2.6. The guarantee a story proves, and what it must never assert (an attribute the story writes itself, native browser behavior), are `storybook-write`'s Behavior rules (`SB-PAGE-08`).

### What the version and the browser add

- An assertion must be able to fail (`TS-CORE-07`). If the story passes `disabled`, `toBeDisabled()` alone proves little: assert the consequence (the handler was not called, Tab does not land on it). For a layout component, the consequence is the layout itself: the computed style (`getComputedStyle(element).gap`) or where the children sit (`getBoundingClientRect()`).
- One guarantee per `play`. When one story must prove two close guarantees (a click activates, and so do Enter and Space), use one `step` per guarantee.
- `userEvent.click(element)` from the `play` context took one argument in the checked version: a second argument failed the type check (`Expected 1 arguments, but got 2`).
- A disabled button often has `pointer-events: none`: `userEvent.click` cannot click it and throws. Prove "blocked" with `toBeDisabled()` plus Tab not landing on it, or submit the form around it and assert the handler was not called.
- `userEvent.tab()` does not respect `inert`. To prove an inert region is skipped, call `element.focus()` and assert `not.toHaveFocus()`.
- Content rendered in a portal (dialog, sheet, popover) is outside `canvas`: query it with `screen` or `within(document.body)`.
- Right after something opens with a fade, wrap the visibility assertion in `waitFor`. For hover, read a computed style before and after `userEvent.hover`, inside `waitFor`; if it cannot be read reliably, leave the state to the picture and say so.
- Leave the story stable: close what the `play` opened (Escape, once per open level). If the `play` moved focus on a story that gets a picture, end with `(document.activeElement as HTMLElement | null)?.blur()`. The a11y check and the picture then see a settled page.

### A click calls the handler

```tsx
export const ClickCallsOnClick: Story = {
  args: { onClick: fn() },
  render: (args) => <ComposedButton {...buttonControlArgs} onClick={args.onClick} />,
  play: async ({ args, canvas, userEvent }) => {
    await userEvent.click(canvas.getByRole('button', { name: 'Save' }))
    await expect(args.onClick).toHaveBeenCalledOnce()
  },
}
```

### Loading blocks the action

The assertions below were run and pass on a Button that sets the native `disabled` attribute while loading (the run used a single-file story; only the render line differs here).

```tsx
export const LoadingBlocksTheAction: Story = {
  args: { onClick: fn() },
  render: (args) => <ComposedButton {...buttonControlArgs} loading onClick={args.onClick} />,
  play: async ({ args, canvas, userEvent }) => {
    const button = canvas.getByRole('button', { name: /Save/ })
    await expect(button).toBeDisabled()
    await expect(button).toHaveAttribute('aria-disabled', 'true')
    await userEvent.tab()
    await expect(button).not.toHaveFocus()
    await userEvent.keyboard('{Enter}')
    await expect(args.onClick).not.toHaveBeenCalled()
  },
}
```

### Typing changes the value

```tsx
export const TypingChangesTheValue: Story = {
  render: () => <ComposedInput {...inputControlArgs} label="Email" />,
  play: async ({ canvas, userEvent }) => {
    const input = canvas.getByLabelText('Email')
    await userEvent.type(input, 'ana@example.com')
    await expect(input).toHaveValue('ana@example.com')
  },
}
```

### What to prove, by kind of component

The cases of each guarantee (the boundary, the invalid class, the invalid transition) come from `test-fundamentals` § 3.3; this table says what a user of each kind of component notices.

| Component | What to prove |
| --- | --- |
| Button | Click calls the handler. Enter or Space activates it. Loading and disabled do not call it. |
| Text input | Typing changes the value. Tab focuses it. A disabled input does not take focus. |
| Checkbox, switch | Click toggles it. Space toggles it. The checked state changes. |
| Dialog, popover | It opens from its trigger. Focus moves inside. Escape closes it. Focus returns to the trigger. |
| List or table with data | The rows from the data are there. Sorting or filtering changes the rows. Selecting a row calls the handler. |
| Form | Submit with valid data calls the handler with the typed values. Submit with invalid data shows the error and does not call it. |
| Page shell | The main journey, one `step` per stage. |

### Proof that a play can fail

Before a new play is called done, break the **component** on purpose and watch the story go red (`TS-TEC-08`, `TS-SUI-04`; [Test Fundamentals](../../docs/testing/test-fundamentals.md) § 3.4): drop the `onClick` call, remove the `disabled` while loading, return early from the key handler. Never change the expected value: a play that fails when its own expectation changes proves nothing about the component.

Break it where no one else's work is: a scratch copy, or a change you revert and confirm with a clean `git diff` of the component. A reviewer who did not write the component uses a scratch copy only. A play that no plausible defect turns red is deleted (`TS-SUI-10`).

## Visual comparison

### Which stories get a picture

A story that shows a look:

- every Layouts story, in each `state` the formation ships;
- every Usages story;
- every Behavior story that proves a look value (a size, a variant, a structural state).

Not the Playground (its look is whatever the controls say), not the API Reference, and not a Behavior story that only proves behavior.

One picture per story. The picture test renders the preview's default theme only: say in the report which theme the pictures cover and which they do not.

### What makes a picture stable

- No running animation or transition. A spinner is paused; the picture test in the reference does it with one style tag.
- Fixed dates and clock. No random data.
- No remote images or fonts: `data:` URIs, as `storybook-write` requires.
- Fixed viewport.
- The `play` has finished and everything it opened is closed.
- No focus ring or hover left on an element by accident.

### Which tool: detect, do not choose

Look at `package.json` and the Vitest config.

- **`@chromatic-com/storybook` is installed.** The project uses Chromatic. It photographs every story on its own service, needs an account and a token, and does not run locally.
  - Write nothing per story except exclusions: `parameters: { chromatic: { disableSnapshot: true } }` on the Playground and on behavior-only stories. The same parameter excludes a component or the whole project.
  - `parameters.chromatic.modes` runs a story in several named modes, such as themes or viewports.
  - A person accepts the baselines in Chromatic. Report that nothing was run locally.
- **A Vitest project for pictures exists.** Look for `toMatchScreenshot` or a `*.visual.test.*` include. Write the picture test (next section).
- **Neither.** The project has no visual comparison. Do not install anything silently. Report it and propose the Vitest setup in [references/visual-setup.md](references/visual-setup.md). Add it only when the person agrees.

### The Vitest picture test

Write `<component>.visual.test.tsx` next to the stories: one `test` per story, named after the story. The screenshot name is `<component>-<page>-<story>` in kebab-case, written out (`button-layouts-long-text`), never built with `toLowerCase()`. The file that was run for real is in [references/visual-setup.md](references/visual-setup.md).

Reference images are stored next to the test file, in `__screenshots__/<test file name>/`, named `<name>-<browser>-<platform>.png`. Example: `__screenshots__/button.visual.test.tsx/button-layouts-default-chromium-linux.png`.

### Running it

Use the name of the project's picture project (`visual` in the reference), with the same scoped filter:

```sh
bunx vitest run --project=visual --maxWorkers=2 src/primitives/button/
```

1. The first run creates the references and fails by design:

   ```text
   No existing reference screenshot found; a new one was created. Review it before running tests again.
   ```

2. Open each new PNG and look at it. A reference nobody looked at proves nothing.
3. Run again. It must pass.
4. When a story changes on purpose, or a first reference was wrong, update with `--update`. Look at the new images again.

A run that passes says only that the picture did not change, not that the reference is right. Looking at the image is what catches a spinner caught mid-turn or a focus ring left behind. A changed story fails with a message like `402 pixels (ratio 0.01) differ.`

References are per browser and per OS, because the platform is in the file name. Make them where CI runs, or say in the report on which platform they were made and that CI must make its own. Commit the references with the stories. Never loosen the comparison (a threshold) to make a diff pass.

## Network mocks (MSW)

### When

Only for what fetches, usually blocks and page shells. A component that takes its data by props gets its states from `args`, not from a mock. Every request a story makes is answered by a handler: no story depends on a running API, a real URL or a seed database. A module that reaches the server is mocked, never left to fail in the browser (`SB-MOCK-06`).

### One handler per state

Name the handlers by the state they produce; the story that uses each keeps the name and page `storybook-write` gave it.

| Handler | Response |
| --- | --- |
| `loaded` | the loaded response |
| `loading` | a response that never arrives: `await delay('infinite')` |
| `error` | status 500, or `HttpResponse.error()` for a network failure |
| `empty` | an empty list |

Confirm `delay('infinite')` in the installed `msw`.

### Where handlers live

Follow the project: read the preview and a story that is already mocked. One real project keeps handlers in `src/mocks/<name>.ts`, one export per state, and starts the worker only for story files tagged `msw`.

Without a convention, put a `<component>.mocks.ts` file next to the stories, exporting an object with one handler per state. The mocked data reuses the type the server exports, never a shape typed again by hand (`SB-MOCK-07`), so a change in the API type breaks the mock at type-check time. As with a module mock (`SB-MOCK-04`), a story's handlers are set in `beforeEach`. A full `ProjectList` example is in [references/network-mocks.md](references/network-mocks.md).

### Check the installed addon version first

Read `node_modules/msw-storybook-addon/README.md`. The examples here are version 3. Version 2 used `parameters.msw.handlers`; the docs point to `npx msw-storybook-migrate` to upgrade. In version 3:

- The preview registers the loader: `import { mswLoader } from 'msw-storybook-addon/csf3'` and `loaders: [mswLoader()]`.
- The worker script is generated once with `npx msw init ./public --save`, into Storybook's static directory.
- A story sets its handlers in `beforeEach`. The meta's `beforeEach` and the preview work too.
- Handlers are reset between stories automatically.

### Unhandled requests

`mswLoader` accepts a function that creates and starts the worker. In it, `worker.start({ onUnhandledRequest: ... })` decides what happens to a request no handler matches; `'bypass'` lets it reach the network. Find that setting in the preview. If it is `'bypass'`, a missing handler fails silently: after writing, run the story tests, check that no request error appears in the output, and say in the report what you checked.

### Mock at the network

When MSW is set up, do not mock by swapping the component's fetch function, and do not pass fake props to something that normally fetches. If MSW is not installed or configured and the thing fetches, report it and propose the setup. Do not add it silently.

## Report

| Story (page) | What it proves (play) | Picture (yes/no, why) | Mock | Turns red when |
| --- | --- | --- | --- | --- |
| ClickCallsOnClick (Behavior) | Click calls `onClick` | No: behavior only | None: data by props | `onClick` is not called |
| Default (Layouts) | — | Yes: the base formation | None | — |

Then:

- Each command run: time, files, tests, passed, failed, skipped, and the theme project it ran in.
- References created or updated, the platform they were made on, and that you looked at them.
- What was not run, and why (the other theme projects are CI's).
- Guarantees with no Behavior story, for `storybook-write`.
- What was proposed and not done.

## Self-check

- [ ] Every `expect` and `userEvent` call is awaited; every callback is a `fn()` in `args` and is asserted.
- [ ] Every query is by role, label or accessible name.
- [ ] Every new play went red when the component was broken, and the component's diff is clean again.
- [ ] Every play leaves no popup open and no stray focus on a pictured story.
- [ ] Pictures cover the Layouts, Usages and look-value stories, never the Playground; every new reference was looked at.
- [ ] Every request of a fetching story is answered by a handler.
- [ ] Every filter ends in `/`, the selection was listed first, and one theme project ran with at most two workers.
- [ ] No story was added, renamed or moved: those go to `storybook-write`.

## References

- [references/visual-setup.md](references/visual-setup.md): the picture test that was run, and the Vitest project and setup file for a project with no visual comparison.
- [references/network-mocks.md](references/network-mocks.md): a `ProjectList` block with one handler per state.
- [Storybook - Testes e Interações](../../referencias/storybook-testes-e-interacoes.md) (pt-BR): `SB-TEST-01` to `SB-TEST-10`, `mount`, the runner, the antipatterns.
- [Storybook - Mocking](../../referencias/storybook-mocking.md) (pt-BR): `SB-MOCK-*`, module mocks and MSW.
- [Test Scope](../../docs/testing/test-scope.md): `TEST-SCOPE-*`, the scoped run.
- [Test Fundamentals](../../docs/testing/test-fundamentals.md): `TS-*`, the cases and the proof that a test can fail.
