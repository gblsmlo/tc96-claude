---
name: sb-test
description: Use when existing stories must prove something — "add tests to these stories", "write the play function", "test the Button stories", "add interaction tests", "add visual regression for this component", "mock the API in this story", "this story needs MSW handlers", "does the click really call the handler". Reads the stories, the component and the project's Storybook and Vitest setup, then writes `play` functions that prove behavior, pictures that pin the look (with whichever visual tool the project already has), and network mocks for stories that fetch. Runs only the stories of the component and reports counts. Not for deciding which stories exist and how they are named (sb-plan), writing the story file, args or docs (sb-write), or accessible names, keyboard requirements and the a11y policy (sb-a11y).
tags:
  - skill
  - storybook
  - testing
---

# sb-test

Make the stories prove something. A story that only renders catches almost nothing.

Three parts: interactions (a `play` function that does what a user does), visual comparison (a picture of each story that shows a look) and network mocks (handlers that answer every request a story makes). It works on story files that already exist.

## Before you use any API

The Storybook, Vitest and MSW APIs change between versions. Confirm each import, option and signature below in the installed version before you use it. If the installed version differs, trust it and say so in the report.

Read `node_modules/storybook`, `node_modules/msw-storybook-addon/README.md`, `node_modules/@vitest/browser` and the official docs of each tool. In a monorepo, start from the Storybook app's own `node_modules`. Some package managers keep a package only in their store folder (`node_modules/.bun/`, `node_modules/.pnpm/`): search there when the direct path is missing.

The examples were checked on Storybook 10.6.1, Vitest 4.1.11 (browser mode, Playwright) and msw-storybook-addon 3.0.3.

## Steps

1. Read the story file and the component source.
2. Read the project:
   - `.storybook/preview.*`: loaders, MSW setup, themes.
   - The Vitest config: which projects exist, which themes they run.
   - `package.json`: which visual tool is installed.
   - The project guide: the scoped test command.
3. Decide, story by story, what needs a `play`, what gets a picture and what needs a mock. A Primitive or a Pattern that takes its data by props needs no mock. Say so in the report.
4. Write.
5. Before you run anything:
   - Check that no other test run or Storybook server is active, for example with `ps aux | grep -E "vitest|storybook"`. One heavy run at a time.
   - List what your path selects, without running it: `bunx vitest list --project=storybook <path>`. It starts the browser too, so it counts as a heavy run.
   - Never run with an empty filter.
6. Run only the stories of the component. When the test config has one project per theme, run each of them. Report the counts.

With `@storybook/addon-vitest`, every story is a test. It renders, runs its `play`, and the accessibility check runs after. A scoped run in one real project:

```sh
bunx vitest run --project=storybook src/primitives/button
# Test Files  1 passed (1)
#      Tests  5 passed (5)   (about 18 s)
```

The path filter matches by substring of the file path. Your command may differ: use the one in the project guide.

## Interactions (`play`)

`play` is a field of a story. It receives `canvas` (Testing Library queries scoped to the story), `userEvent` (already set up), `args`, `step` and `mount`. Import `expect` and `fn` from `storybook/test`. `within` and `waitFor` come from the same module.

A `play` proves what a user would notice: a click calls the handler, a key activates, typing changes the value, disabled and loading block the action, focus lands where it should, something opens and closes.

It does not prove looks. That is the picture. It does not re-check the accessibility rules either. That check runs by itself after the `play`.

### Rules

- Put the `play` on the story that already shows that state. `Loading` proves that loading blocks the action. `Playground` or the first story proves the main action.
- Add a new story only when no existing story sets up the situation. Name it after what it guarantees, verb first (`SubmitsOnEnter`). The full naming rule is in sb-plan.
- One guarantee per `play`. Several assertions are fine when they prove the same guarantee. When one story must prove two close guarantees (a click activates, and so do Enter and Space), use one `step` per guarantee.
- Find elements the way a user does: by role and accessible name, or by label. Never by class, test id or DOM position. If a form control cannot be found because the story gives it no label, add the label to the story and say so in the report. Do not fall back to the placeholder.
- Every assertion must be able to fail. Do not assert what the story wrote itself. If the story passes `disabled`, `toBeDisabled()` alone proves little. Assert the consequence: the handler was not called, or the element cannot take focus. Never assert a class name. For a layout component, the consequence is the layout itself: assert the computed style (`getComputedStyle(element).gap`) or where the children sit (`getBoundingClientRect()`).
- Callbacks are `fn()` in `args`. Assert the call with `toHaveBeenCalledOnce()` or `not.toHaveBeenCalled()`.
- Await every `expect` and every `userEvent` call.
- `userEvent.click(element)` from the `play` context took one argument in the checked version: a second argument failed the type check (`Expected 1 arguments, but got 2`).
- Leave the story stable. Close what the `play` opened (press Escape). If the `play` moved the focus with Tab on a story that gets a picture, end by removing it: `(document.activeElement as HTMLElement | null)?.blur()`. The a11y check and the picture then see a settled page.
- Prove once that a new `play` can fail: change one expected value, see the story fail, restore it.

### A click calls the handler

```tsx
export const Playground: Story = {
  args: { children: 'Save', onClick: fn() },
  play: async ({ args, canvas, userEvent }) => {
    await userEvent.click(canvas.getByRole('button', { name: 'Save' }))
    await expect(args.onClick).toHaveBeenCalledOnce()
  },
}
```

### Loading blocks the action

Every line below was run and passes, on a Button that sets the native `disabled` attribute while loading.

```tsx
export const Loading: Story = {
  args: { loading: true },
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

A disabled button often has `pointer-events: none`. `userEvent.click` cannot click it and throws. Prove "blocked" another way: `toBeDisabled()` plus Tab does not land on it, or submit the form around it and assert the handler was not called.

### Typing changes the value

```tsx
export const Playground: Story = {
  render: (args) => (
    <div className="grid gap-1.5">
      <label htmlFor="email">Email</label>
      <Input id="email" {...args} />
    </div>
  ),
  play: async ({ canvas, userEvent }) => {
    const input = canvas.getByLabelText('Email')
    await userEvent.type(input, 'ana@example.com')
    await expect(input).toHaveValue('ana@example.com')
  },
}
```

`canvas.getByRole('textbox', { name: 'Email' })` works too.

### Keyboard and hover

A state that exists only through interaction is proven here.

```tsx
await userEvent.tab()
await expect(button).toHaveFocus()
await userEvent.keyboard('{Enter}')
```

For hover, `userEvent.hover(element)` exists. Read a computed style before and after, inside `waitFor`, because a transition may delay it. If the style cannot be read reliably, leave the state to the picture and say so in the report.

Three cases found on a page shell:

- `userEvent.tab()` does not respect the `inert` attribute. To prove an inert region is skipped, call `element.focus()` and assert `not.toHaveFocus()`.
- Content rendered in a portal (a sheet, a dialog) is outside `canvas`. Query it with `within(document.body)`.
- Right after something opens with a fade, wrap the visibility assertion in `waitFor`.

Group long flows with `step('label', async () => { ... })`.

### What to prove, by kind of component

| Component | What to prove |
| --- | --- |
| Button | Click calls the handler. Enter or Space activates it. Loading and disabled do not call it. |
| Text input | Typing changes the value. Tab focuses it. A disabled input does not take focus. |
| Checkbox, switch | Click toggles it. Space toggles it. The checked state changes. |
| Dialog, popover | It opens from its trigger. Focus moves inside. Escape closes it. Focus returns to the trigger. |
| List or table with data | The rows from the data are there. Sorting or filtering changes the rows. Selecting a row calls the handler. |
| Form | Submit with valid data calls the handler with the typed values. Submit with invalid data shows the error and does not call it. |
| Template (a whole page) | The main journey end to end, one `step` per stage. |

## Visual comparison

### Which stories get a picture

Every story that shows a look: `Variants`, `Sizes`, `States`, `Loading`, `Empty`, the error story, `LongText`, each Block and Template story. Not `Playground`: its look is whatever the controls say. Not a story that exists only to prove behavior.

One picture per story, per theme the project supports. If the picture tool covers only one theme, say which one in the report.

### What makes a picture stable

- No running animation or transition. A spinner is paused. The picture test in the reference does it with one style tag.
- Fixed dates and clock.
- No random data.
- No remote images or fonts loaded from the network.
- Fixed viewport.
- The `play` has finished and everything it opened is closed.
- No focus ring or hover left on an element by accident.

### Which tool: detect, do not choose

Look at `package.json` and the Vitest config.

- **`@chromatic-com/storybook` is installed.** The project uses Chromatic. It photographs every story on its own service, needs an account and a token, and does not run locally.
  - Write nothing per story except exclusions: `parameters: { chromatic: { disableSnapshot: true } }` on `Playground`. The same parameter excludes a component or the whole project.
  - `parameters.chromatic.modes` runs a story in several named modes, such as themes or viewports.
  - A person accepts the baselines in Chromatic. Report that nothing was run locally.
- **A Vitest project for pictures exists.** Look for `toMatchScreenshot` or a `*.visual.test.*` include. Write the picture test (next section).
- **Neither.** The project has no visual comparison. Do not install anything silently. Report it and propose the Vitest setup in [references/visual-setup.md](references/visual-setup.md). Add it only when the person agrees.

### The Vitest picture test

Write `<component>.visual.test.tsx` next to the stories: one `test` per story, named after the story. The screenshot name is `<component>-<story>` in kebab-case. The file that was run for real is in [references/visual-setup.md](references/visual-setup.md).

Reference images are stored next to the test file, in `__screenshots__/<test file name>/`, named `<name>-<browser>-<platform>.png`. Example: `__screenshots__/button.visual.test.tsx/button-sizes-chromium-linux.png`.

### Running it

Use the name of the project's picture project. In the setup of the reference it is `visual`.

```sh
bunx vitest run --project=visual src/primitives/button
```

1. The first run creates the references and fails by design:

   ```text
   No existing reference screenshot found; a new one was created. Review it before running tests again.
   ```

2. Open each new PNG and look at it. A reference nobody looked at proves nothing.
3. Run again. It must pass.
4. When a story changes on purpose, or a first reference was wrong, update with `--update`. Look at the new images again.

A run that passes says only that the picture did not change. It does not say the reference is right. Looking at the image is what catches a spinner caught mid-turn or a focus ring left behind.

A changed story fails with a message like `402 pixels (ratio 0.01) differ.`

References are per browser and per OS, because the platform is in the file name. References made on one OS do not serve another. Make them where CI runs, or say in the report on which platform they were made and that CI must make its own. Commit the references with the stories.

Never loosen the comparison (a threshold) to make a diff pass.

## Network mocks (MSW)

### When

Only for things that fetch, usually Blocks and Templates. A component that takes its data by props gets its states from `args`, not from a mock.

Every request a story makes is answered by a handler. No story depends on a running API, a real URL or a seed database.

### One handler per state

Use the same names as the stories:

| Story | Handler |
| --- | --- |
| `Default` | The loaded response |
| `Loading` | A response that never arrives: `await delay('infinite')` |
| `ErrorState` | Status 500, or `HttpResponse.error()` for a network failure |
| `Empty` | An empty list |

Confirm `delay('infinite')` in the installed `msw`.

### Where handlers live

Follow the project. Read the preview and a story that is already mocked. One real project keeps handlers in `src/mocks/<name>.ts`, one export per state, and starts the worker only for story files tagged `msw`.

Without a convention, put a `<component>.mocks.ts` file next to the stories. It exports an object with one handler per state. The mocked data uses the type the component uses, so a change in the API type breaks the mock at type-check time. A full `ProjectList` example (the mocks file and four stories) is in [references/network-mocks.md](references/network-mocks.md).

### Check the installed addon version first

Read `node_modules/msw-storybook-addon/README.md`. The examples here are version 3. Version 2 used `parameters.msw.handlers`; the docs point to `npx msw-storybook-migrate` to upgrade. In version 3:

- The preview registers the loader: `import { mswLoader } from 'msw-storybook-addon/csf3'` and `loaders: [mswLoader()]`.
- The worker script is generated once with `npx msw init ./public --save`, into Storybook's static directory.
- A story sets its handlers in `beforeEach`. The meta's `beforeEach` and the preview work too.
- Handlers are reset between stories automatically.

### Unhandled requests

`mswLoader` accepts a function that creates and starts the worker. In it, `worker.start({ onUnhandledRequest: ... })` decides what happens to a request no handler matches. `'bypass'` lets it reach the network.

Find that setting in the preview. If it is `'bypass'`, a missing handler fails silently. After writing, confirm that every request of each story is matched: run the story tests, check that no request error appears in the output, and say in the report what you checked.

### Mock at the network

When MSW is set up, do not mock by swapping the component's fetch function, and do not pass fake props to something that normally fetches. If MSW is not installed or configured and the thing fetches, report it and propose the setup. Do not add it silently.

## Report

| Story | What it proves (play) | Picture (yes/no, why) | Mock |
| --- | --- | --- | --- |
| Playground | Click calls `onClick` | No: look follows the controls | None: data by props |
| Loading | Loading blocks the action | Yes: it shows a spinner | None |

Then:

- Each command run: time, files, tests, passed, failed, skipped.
- References created or updated, the platform they were made on, and that you looked at them.
- What was not run, and why.
- What was proposed and not done.

## Not this skill

- Which stories exist and how they are named: sb-plan.
- The story file, its args and its docs: sb-write.
- Accessible names, keyboard requirements, the a11y policy and its exceptions: sb-a11y.
