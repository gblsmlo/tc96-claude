---
description: The syntax of a story file in CSF 4 and CSF 3, and how a project migrates to CSF 4.
docs:
  - https://storybook.js.org/docs/api/csf/csf-next
  - https://storybook.js.org/docs/writing-stories/csf/upgrade
---

# CSF: how the files are written

The syntax of a story file in CSF 4, the same file in CSF 3 for a project
that has not migrated, and how a project migrates. Which format to write
is project.md § 4. What each file sets is architecture.md.

Confirm each import in `node_modules/storybook` of the installed version
before using it.

## CSF 4

**The root file**

```tsx
// button.stories.tsx
import { Button } from '@acme/ui/button'
import { fn } from 'storybook/test'
import preview from '../../../.storybook/preview'

const meta = preview.meta({
  title: 'UI/Button',
  component: Button,
  tags: ['autodocs'],
  args: { children: 'Save', onClick: fn() },
})

export const Default = meta.story()
```

**A group file without a play**

```tsx
// states.stories.tsx — same imports
const meta = preview.meta({
  title: 'UI/Button/States',
  component: Button,
  tags: ['!autodocs'],
  args: { children: 'Save', onClick: fn() },
})

/** The action is not available yet; the user cannot focus or press it. */
export const Disabled = meta.story({ args: { disabled: true } })

/** What the pointer shows before a click. */
export const Hover = meta.story({ parameters: { pseudo: { hover: true } } })
```

**The Behaviors file**

```tsx
// behaviors.stories.tsx — same imports and meta, title 'UI/Button/Behaviors'
import { expect } from 'storybook/test'

export const CallsOnClickOnEnter = meta.story({
  play: async ({ args, canvas, userEvent }) => {
    await userEvent.tab()
    await expect(canvas.getByRole('button', { name: 'Save' })).toHaveFocus()
    await userEvent.keyboard('{Enter}')
    await expect(args.onClick).toHaveBeenCalledOnce()
  },
})
```

| Point | Rule |
| --- | --- |
| The preview import | From the config folder's `preview` file: a relative path, or a package `imports` subpath that resolves to it (`#.storybook/preview`). From any other file the indexer refuses the meta. |
| No default export | The meta is a constant; the stories carry it. |
| How the levels merge | Preview, then meta, then story: `args` shallow, `parameters` deep (an array is replaced), `decorators` and `tags` concatenated. |
| What a story leaves behind | A cookie, storage or a date mock is set in the meta's `beforeEach`, which returns its cleanup. |
| A mock read in a `play` or `beforeEach` | An `fn()` arg read as a mock is wrapped in `mocked()` from `storybook/test`. |
| `.test()` | Experimental; not a `play`, and not used. |

### A story with a render

For a component made of parts, or one that needs state. The data comes from
the fixtures; the markup and the state are in the story:

```tsx
// select.stories.tsx
import { plans } from './select-fixtures'

const meta = preview.meta({
  title: 'UI/Select',
  component: Select,
  subcomponents: { SelectTrigger, SelectContent, SelectItem },
  tags: ['autodocs'],
  args: { onValueChange: fn() },
})

export const Default = meta.story({
  render: function Render({ onValueChange, ...args }) {
    const [value, setValue] = useState('pro')
    return (
      <Select
        {...args}
        onValueChange={(next) => {
          setValue(next)
          onValueChange?.(next)
        }}
        value={value}
      >
        <SelectTrigger aria-label="Plan" />
        <SelectContent>
          {plans.map((plan) => (
            <SelectItem key={plan.id} value={plan.id}>
              {plan.name}
            </SelectItem>
          ))}
        </SelectContent>
      </Select>
    )
  },
})
```

- `render` is a named function (`Render`) when it calls a hook, so the
  hooks lint rule reads it as a component.
- Several stories of the file with the same markup: the `render` goes on the
  meta, and each story has only its `args`.

### An arg the component does not take

Only in the Behaviors and Measures files, for a harness callback such as the
`onSubmit` of a form around the component:

```tsx
import { SelectInForm } from './select-harness'

type FormArgs = { onSubmit: (value: string) => void }

const meta = preview.type<{ args: FormArgs }>().meta({
  title: 'UI/Select/Behaviors',
  component: Select,
  tags: ['!autodocs'],
  args: { onSubmit: fn() },
  render: (args) => <SelectInForm {...args} />,
})
```

- Every story of the file needs the harness: type and `render` on the
  meta, as above.
- Only one story needs it: `meta.type<{ args: FormArgs }>().story({...})`,
  with the arg and the `render` on that story.
- The type is used as written: mark an optional arg with `?`.

### A story from another

- `Default.extend({ args: { disabled: true } })` builds a story from
  another in the same file, with the merge rules above.
- Read another story's values through `Story.composed.args`, never
  `Story.args`.
- Write each `play` as a literal, inline `play` property of its story.
  One inherited through `.extend` gets no `play-fn` tag, and
  `flip-plays.mjs` flips only a play written inline on the story.
- A test outside Storybook mounts a story with `await Default.run()`,
  never `composeStories`.

## CSF 3 (pending migration)

```tsx
// variants.stories.tsx
import { Button } from '@acme/ui/button'
import type { Meta, StoryObj } from '@storybook/react-vite'
import { fn } from 'storybook/test'

const meta = {
  title: 'UI/Button/Variants',
  component: Button,
  tags: ['!autodocs'],
  args: { children: 'Save', onClick: fn() },
} satisfies Meta<typeof Button>
export default meta
type Story = StoryObj<typeof meta>

/** For an action that deletes or cannot be undone. */
export const Destructive: Story = { args: { variant: 'destructive' } }
```

| Point | Rule |
| --- | --- |
| The types | From the framework package the preview imports (`@storybook/react-vite`, `@storybook/nextjs-vite`). |
| `Default` | `export const Default: Story = {}` |
| A `play` | The same function as in CSF 4, as the story's `play` property. |
| An arg the component does not take (Behaviors and Measures only) | `type Args = ComponentProps<typeof Select> & { onSubmit: (value: string) => void }`, then `Meta<Args>` and `StoryObj<Args>`, keeping `component`. Only one story needs it: the arg is optional (`?`), that story sets it and a `render` that takes it out before spreading the rest (`render: ({ onSubmit, ...args }) => <SelectInForm {...args} onSubmit={onSubmit} />`); a meta `render` takes it out too, so it never reaches the DOM. |
| A story from another | `args: { ...Disabled.args, … }` in the same file. A `play` spread this way gets no `play-fn` tag either. |
| No `canvas` or `userEvent` in the play context (Storybook before 8.4) | `within` and `userEvent` from `storybook/test`. |

## Migrating to CSF 4

A change of its own, because it rewrites every story file of a
configuration. Run only when the person says so (review.md § 8).

1. **By hand, `main` and `preview`.** The codemod converts story files
   only.
   - `.storybook/main.ts` exports `defineMain({...})` from
     `@storybook/<framework>/node` in place of a `StorybookConfig` object.
   - `.storybook/preview.ts` exports `definePreview({...})` from
     `@storybook/<framework>`, with each addon as a call in `addons`
     (`addons: [addonA11y()]`; an official addon is a default import, a
     community addon a namespace import).
2. **The codemod**, once per config folder:

   ```sh
   npx storybook automigrate csf-factories --config-dir <path to .storybook>
   ```

3. **Read `git diff`** for what it has to leave:
   - story files import the preview (the rule above);
   - an `fn()` arg read as a mock is wrapped in `mocked()` (codemod
     `csf-next-mocked-args`);
   - `Story.args` and `Story.parameters` read from another story became
     `Story.composed.args` and `Story.composed.parameters`;
   - a `vitest.setup.ts` that only called `setProjectAnnotations` is
     removed: the Vitest addon does it.
