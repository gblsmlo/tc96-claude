---
name: sb-a11y
description: Use when stories must be made accessible or checked for accessibility — "make these stories accessible", "fix the a11y violations", "axe fails on this story", "does this component pass a11y", "check the accessibility of the Button stories", "this input has no label". Reads the project's global a11y policy, checks that every story gives assistive technology a name, a state and a keyboard path, fixes the story first, runs the scoped story tests, and reports what each story guarantees and what the tool cannot see. Never changes the policy and never silences a story. Not for deciding which stories exist (sb-plan), writing the story file (sb-write), or writing a play function, visual comparison or network mocks (sb-test).
tags:
  - skill
  - storybook
  - accessibility
---

# Storybook a11y

Make each story accessible under the project's global policy. The policy is Storybook configuration in `.storybook/preview.*`. It is never set per story.

This skill does not change the policy. It makes stories pass it, and it says what the tool cannot see.

## Before you use any option

The Storybook API changes between versions. Confirm every option below in the installed version before you use it:

- Read the types of `node_modules/@storybook/addon-a11y` (`dist/*.d.ts`). In a monorepo, look in the Storybook app's own `node_modules`.
- Read the official docs page "Accessibility tests" for that version.

If an option here differs from the installed version, trust the installed version and say so in the report.

## What the addon does

- The addon is `@storybook/addon-a11y`. It runs axe on each story.
- The policy lives in `.storybook/preview.ts`, under `parameters.a11y`:
  - `test`: `'error'` fails the story test in the UI and in CI. `'todo'` only warns in the UI. `'off'` skips the check in tests.
  - `context`: what axe includes and excludes.
  - `config`: passed to axe configure. It holds `rules`.
  - `options`: passed to axe run.
- With the Vitest addon (`@storybook/addon-vitest`), the axe check runs for every story inside the story test run, in each configured theme or project.
- The docs state that axe catches up to 57% of WCAG issues. The panel's "Incomplete" tab lists what a person must confirm by hand.

A real global config:

```ts
// .storybook/preview.ts
const preview: Preview = {
  parameters: {
    a11y: {
      // Base UI focus guards are aria-hidden sentinels with tabindex=0 by design.
      context: { exclude: ['[data-base-ui-focus-guard]'] },
      test: 'error',
    },
  },
}
```

## Steps

1. Read `.storybook/preview.*`. Find `parameters.a11y`. Note the `test` level and any `context.exclude`.
   - No `a11y` block, or the addon is not installed: stop and report it. Setting the policy is a project decision. Propose it. Do not add it per story.
2. For each story of the component, read the story and the component. Check every guarantee in the next section.
   - Search the story file for `a11y` first. A story that already silences the check (see "Exceptions") hides its failures from the run: remove the silencing before you run.
   - If the project has its own accessibility document, read it. Its rules for exceptions and records come on top of this skill.
3. Run the project's story tests, scoped to the changed stories. Never the whole suite.
   - First check that no other test run or Storybook server is already running.
   - Find the scoped command in the project's own guide or `package.json`. One example project uses `cd apps/storybook && bunx vitest run --project=storybook --project=storybook-dark <path to the story folder>`, one project per theme. Yours may differ.
   - When the test config has one project per theme (light, dark), run each of them for the folder.
   - Read each violation. Note the counts: files, tests, passed, failed, skipped.
4. Fix in this order:
   1. The story: a missing label, a missing name, a fake state.
   2. The component: if it is out of scope, report the defect and do not edit it.
   3. A narrow exception, only last (see "Exceptions").
5. Report (see "Report").

## What every story must guarantee

### Every interactive element has an accessible name

An icon-only button needs `aria-label`. An input is never rendered alone. The story gives it a visible `<label htmlFor>` (preferred) or an `aria-label`. This holds for every story, also one that only sets `args` or only adds a decorator: move it to a `render` that holds the label. A placeholder is not a name, even when the tool accepts it.

```tsx
export const IconOnly: Story = {
  args: { size: 'icon', 'aria-label': 'Close dialog', children: <XIcon /> },
}

export const Playground: Story = {
  render: (args) => (
    <div className="grid gap-1.5">
      <label htmlFor="email">Email</label>
      <Input id="email" {...args} />
    </div>
  ),
}
```

### Each instance in a grid has its own id and name

A story that renders several instances (a `States` or `Sizes` grid) gives each one its own id and its own name. Duplicate ids fail. Five inputs all called "Email" fail too. In a grid of the same icon-only button, the name is the action plus the value shown: "Add (icon-sm)". The tool may pass both, so check them by reading the story.

```tsx
export const States: Story = {
  render: () => (
    <div className="grid gap-4">
      <div className="grid gap-1.5">
        <label htmlFor="input-default">Default</label>
        <Input id="input-default" />
      </div>
      <div className="grid gap-1.5">
        <label htmlFor="input-invalid">Invalid</label>
        <Input id="input-invalid" aria-invalid="true" aria-describedby="input-invalid-error" />
        <p id="input-invalid-error">Enter a valid email.</p>
      </div>
      <div className="grid gap-1.5">
        <label htmlFor="input-disabled">Disabled</label>
        <Input id="input-disabled" disabled />
      </div>
    </div>
  ),
}
```

### State reaches assistive technology, not just the screen

- Disabled uses the `disabled` attribute.
- Invalid uses `aria-invalid="true"`. The error text is linked with `aria-describedby`.
- Loading or busy is exposed. For example, a Button sets `aria-disabled` and renders a spinner with `role="status"`.
- The story sets the real attribute. It never fakes the look with a class such as `border-red-500`.

### Contrast passes in every theme the project tests

The project may test light and dark. A story does not hardcode colors. It uses the component's tokens. If contrast fails, the fix is in the component or the theme. Report it. Do not hide it.

### Keyboard works

Every interactive story is reachable with Tab, shows a visible focus indicator, and activates with the expected key. What must be proven, per kind of component:

- Button: Tab reaches it. Enter and Space activate it.
- Text input: Tab reaches it. Typing changes the value.
- Checkbox or switch: Tab reaches it. Space toggles it.
- Dialog or popover: focus moves inside on open. Escape closes it. Focus returns to the trigger.
- Menu or listbox: arrow keys move the active item. Enter selects. Escape closes.

The proof is a `play` function. Axe does not prove keyboard behavior. This skill does not write the `play`: that is the topic of sb-test. When no `play` proves it yet, report the keyboard row as "not verified" and name what must be proven.

### Disabled and loading do nothing

A disabled element is not focusable and does not activate. A loading button does not fire its click.

### Meaning is not carried by color alone

When a story shows a full field in an error state, it has error text or an icon. A red border alone is not enough.

### Content the story adds is clean

Headings, landmark wrappers and placeholder text added by the story must not create violations. Keep heading levels in order. Do not add a second `main`.

## Exceptions

Never silence a story. Do not set `parameters.a11y.test: 'off'` or `'todo'` on a story. Do not set `parameters.a11y.disable` or `globals: { a11y: { manual: true } }` on a story. If a story already has one of them, remove it and fix what it was hiding. Those make a failure go away without fixing it. The level is global.

If a rule truly cannot pass for a reason outside the story (a third-party sentinel element, a known false positive), disable that one rule on that one story. Limit it with `selector` when possible. Add a comment with the reason. Tell the person.

```ts
export const States: Story = {
  parameters: {
    a11y: {
      config: {
        // <why this rule cannot pass here, and who decided>
        rules: [{ id: 'color-contrast', selector: '[data-disabled]', enabled: false }],
      },
    },
  },
}
```

Confirm this exact shape in the installed addon version before you use it.

If the same exception is needed in many stories, it is not an exception. It belongs in the global config, and that is the person's decision. Ask.

## What the tool does not check

Report these as "not verified by the tool", unless a `play` function proves them:

- Focus order makes sense.
- The name describes the action ("Close dialog", not "Button").
- Focus returns to the trigger after closing.
- The layout works at 200% zoom.
- A screen reader announces changes (loading, errors, new content).

A green axe run is not "accessible". Say what was checked and what was not.

## Report

| Story | Guarantees checked | Result | Proof |
| --- | --- | --- | --- |
| Sizes | Name on every button | Fixed | axe run |
| Disabled | Not focusable, no click | Pass | play |
| Loading | Busy state exposed | Pass | read in code |
| Dialog | Focus returns on close | Not checked | not verified |

One row per story. Proof is one or more of: axe run, play, read in code, not verified.

After the table, add:

- The test run: command, time, files, tests, passed, failed, skipped.
- Exceptions added, each with its reason. Write "none" if there are none.
- Component defects found and not fixed.
- What the tool did not check (the list above).

## Not this skill

- Which stories exist and their names: sb-plan.
- The story file itself: sb-write.
- How a `play` function is written, visual comparison, network mocks: sb-test.
