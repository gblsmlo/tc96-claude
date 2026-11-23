# The six pages of a component

Rules and their reasons: [Storybook - Páginas de Componente](../../../referencias/storybook-paginas-de-componente.md) (`SB-PAGE-*`). This file is the how: the order of work, the skeleton of each file, and the worked example.

Worked example: `UI/Alert` in `tc96-parttens` — `apps/storybook/src/ui/alert/`, with the guide `Get Started/Component Docs` in `apps/storybook/src/get-started/component-docs.mdx`.

---

## Order of work

The process below is the one that held across thirteen rounds of documenting more than fifty components, each with an independent review. Each step ends with a check; do not start the next step until it holds.

1. **Read before writing.** The project's `AGENTS.md`/`CLAUDE.md`, the component's source (every exported part, its props, `data-*` attributes and optional children), its existing stories and their `play`s, one component already on the six pages (the closest precedent: a combobox for an autocomplete, a collapsible for an accordion), and the upstream docs page for what the component is for. Note what the project forbids (comments in components, references to the upstream library, writing to its decision record).
   *Done when* you can name every part and the precedent you will follow.
2. **Make sure the component exists.** If it is not in the ui package yet, add it the project's way (`bun run sync:coss <item>` in tc96-parttens), after confirming the item name on the upstream installation section. Change nothing else in the ui package; if it needs an npm dependency the project does not have, stop and report it.
   *Done when* the project's registry check (`check:coss`) passes and `git status` shows only the new file and its manifest entry.
3. **Read the primitive, not only the wrapper.** For every part, open the primitive it wraps in `node_modules` at the installed version (Base UI: the part's `.js`, its `DataAttributes`/state mapping and the `ChangeEventReason` types). Write down what each part really sets: every `data-*` attribute (including the ones the primitive adds that the wrapper never mentions), defaults that combine with context (`prop || contextDisabled`), complete enumerations (close reasons), and behavior the primitive dropped (Base UI 1.8.0 accordions no longer move focus with the arrow keys).
   *Done when* each fact you will write has a file and line behind it.
4. **Inventory.** List: the look and state props and their values (they become `Stories`), the behavior-only props (they become `Behavior` and the API Reference, never controls), the optional parts and the element switch (Playground toggles and `Layouts`), the guarantees the old stories test and the ones the component makes (`Behavior`), and the real cases (`Usages`).
5. **Support files** in `<stories-root>/<layer>/<component>/`: `<component>-variants.ts` (value lists; sample data goes in `<component>-data.ts`), `<component>-controls.ts` (Playground args, defaults, argTypes), `<component>-layouts.tsx` (`Composed<Component>` and every composition more than one page renders, Usages ones included), `<component>-frame.tsx` (width decorator; `-canvas.tsx` when `-frame` would read as a part) — only the ones with something to hold. Folder trees for a component, a node with two root components and a pattern with child nodes: [`estrutura.md`](estrutura.md).
6. **API Reference:** `api-reference.stories.tsx` (hidden, holds `Anatomy`) and `api-reference.mdx` from the template, written from the notes of step 3, never from the wrapper alone. A wrapper is not an alias: say what it changes (`Command` sets `autoHighlight` and `keepHighlight`). A `min-h-*` is a minimum, not the height. A selector is described as written (`[role=group]+&` is "directly after another group").
7. **Playground**, then **Stories** (every naming prop and the element switch excluded from its controls), **Behavior**, **Usages**, **Layouts**.
8. **Behavior, held to its rules while writing it:** one guarantee per story; every `fn()` asserted; every popup the play opens or the story renders open is closed before the play ends; no assertion on what the story itself writes (an `aria-label`, `type="button"`, a class, an `aria-labelledby`, a rule of the example theme); hiding proved with `isInaccessible`; interactive content proved reachable by keyboard; a component bug documented and reported, never locked in by a test.
9. **Accessibility found by axe.** A failure in the story's own markup is fixed in the story. A failure in the component's own classes is not hidden with an axe exception: measure the ratio and the class, and report it. When the owner has approved the fix (in tc96-parttens: the color's opacity modifier, `text-muted-foreground/96`, never a token), apply it in the component, check every surface the text sits on in both themes (the `popover`, the `background`, and a highlighted `accent` row in dark), and record the before and after ratios in the project's accessibility doc. A missing name the consumer can supply (an icon button) is passed in every story, stated in the API Reference, and reported.
10. **Remove what the pages replace:** the root story file that fed autodocs, per-part "API Reference" story files, `parameters.docs.api`/`usage` strings, galleries. Keep every guarantee an old `play` tested — move it to `Behavior`, never drop it.
11. **Sidebar and links:** confirm the `storySort` lists the six sections (`SB-PAGE-01`; adding it is a `storybook-setup` change), update story ids in links (`?path=/story/<id>`) and the component's own docs that name its Storybook pages.
12. **Verify:** Biome on the folder, lint, typecheck, both self-checks (`verificar-paginas.sh` with `STORYBOOK_URL` set, so the MDX links are checked), and the story tests in every theme project **twice** — a story that fails only sometimes is a failure. If the component changed, also run the stories of every other place that renders it. Then open the sidebar and the API Reference in a browser, light and dark, and stop the server by PID.
13. **Review against the criteria before delivering.** Go through `autoverificacao.md` item by item, then, when the work will become a PR, have someone who did not write it grade it against the same criteria (an independent reviewer with only the files and the criteria, not your conclusions). Apply its findings, rerun step 12, and only then deliver.
14. **Deliver.** Do not add to the project's decision record unless the user asks; the decisions, the component findings for the owner (bugs, missing names, dead classes) and the old-to-new story id mapping go in the PR description, with the checks that ran.
---

## Skeletons

The names below are the Alert's; replace `alert`/`Alert` and the args.

### `api-reference.stories.tsx`

```tsx
import type { Meta, StoryObj } from '@storybook/react-vite'
import { Alert, AlertDescription, AlertTitle } from '@acme/ui/alert'
import { Slot } from '../../test-utils/anatomy-slot'

const meta = {
  component: Alert,
  tags: ['!autodocs', '!dev'],
  title: 'UI/Alert/API Reference',
} satisfies Meta<typeof Alert>

export default meta

type Story = StoryObj<typeof meta>

export const Anatomy: Story = {
  render: (args) => (
    <Alert {...args}>
      <AlertTitle><Slot name="AlertTitle" /></AlertTitle>
      <AlertDescription><Slot name="AlertDescription" /></AlertDescription>
    </Alert>
  ),
}
```

A part that only takes effect for a given element (the Alert's icon column opens for an `svg` child) needs a placeholder of that element, not a generic slot.

### `<component>-controls.ts`

```ts
import type { ArgTypes } from '@storybook/react-vite'

export interface AlertControls {
  action: boolean
  description: string
  icon: boolean
  title: string
  variant: AlertVariantName
}

export const alertControlArgs: AlertControls = { action: false, description: '…', icon: true, title: '…', variant: 'default' }

export const alertControlArgTypes: Partial<ArgTypes<AlertControls>> = {
  icon: { control: 'boolean', description: 'Adds the status icon of the variant as the first child.' },
  title: { control: 'text', description: 'Text of `AlertTitle`; empty removes the part.' },
  variant: { control: 'select', description: 'The `variant` of `Alert`.', options: alertVariantNames },
  // one entry per arg
}
```

### `playground.stories.tsx`

```tsx
const meta = {
  args: alertControlArgs,
  argTypes: alertControlArgTypes,
  render: (args) => <ComposedAlert {...args} />,
  tags: ['!autodocs'],
  title: 'UI/Alert/Playground',
} satisfies Meta<AlertControls>

export const Playground: Story = {}
```

### `stories.stories.tsx`

```tsx
const meta = {
  args: alertControlArgs,
  argTypes: alertControlArgTypes,
  parameters: { controls: { exclude: ['variant'] } },
  render: (args) => <ComposedAlert {...args} />,
  tags: ['!autodocs'],
  title: 'UI/Alert/Stories',
} satisfies Meta<AlertControls>

export const Default: Story = {}
export const ErrorVariant: Story = { args: { variant: 'error' }, name: 'Error' }
export const Info: Story = { args: { variant: 'info' } }
```

An export cannot be named `Error` (it shadows the global); name it `ErrorVariant` with `name: 'Error'`. A value that is ambiguous alone gets the prop as prefix (`SizeIconXs`, `name: 'Size icon-xs'`). A component with several look props (variant, size) and state props that change the look (`loading`, `disabled`) gets one story per non-default value of each, never per combination, and the meta excludes every one of them from the controls.

### `behavior.stories.tsx`

One story per guarantee, named by it, each with a `play`; callbacks are `fn()` args; the render reuses a `layouts` composition when one exists.

```tsx
export const Actions: Story = {
  render: ({ onConfirm, onDismiss }) => <ActionAlert onConfirm={onConfirm} onDismiss={onDismiss} />,
  play: async ({ args, canvasElement }) => {
    await userEvent.click(within(canvasElement).getByRole('button', { name: 'Ok' }))
    await expect(args.onConfirm).toHaveBeenCalledOnce()
  },
}
```

### `usages.stories.tsx`

Real text and data in context ("Payment failed", "Your trial ends in 3 days"), a light `play` that checks the content is there.

### `layouts.stories.tsx`

```tsx
const meta = { tags: ['!autodocs'], title: 'UI/Alert/Layouts' } satisfies Meta

export const TitleOnly: Story = { render: () => <TitleOnlyAlert /> }
export const WithoutIcon: Story = { render: () => <WithoutIconAlert /> }
export const WithAction: Story = { render: () => <ActionAlert /> }
```

No args, no controls, and never the base composition itself. Prefer `render: () => <ComposedAlert {...alertControlArgs} icon={false} />` over a hand-written copy, so a layout follows the base when it changes; write a separate composition only when `Composed<Component>` cannot express the structure. An element swap (`render` with an `a`) is a layout (`AsLink`).

---

## Judgment calls

| Case | Decision |
| --- | --- |
| the component has no optional parts and one look prop | `Layouts` is absent; the Playground controls the text and that prop |
| a part only renders inside another component (a menu item) | the skeletons render it inside a frame component shared from `<component>-frame.tsx` |
| the component is a compound with many parts (menu) | one API Reference section per part, in anatomy order; `Layouts` holds the named arrangements of parts |
| an old story tested layout and behavior at once | split: the structure goes to `Layouts`, the assertion to `Behavior` rendering that composition |
| the project writes JSDoc on props | the API Reference props table links to the JSDoc-fed `<ArgTypes>`/`<Controls>` instead of repeating descriptions (`SB-DOC-02`) |
| a boolean state changes the look (`loading`, `disabled`) | a Stories value (one story for `true`) and a Playground control |
| the element changes through `render` (span, link, button) | a Layouts story (`AsLink`) and a Playground control; never a Stories value, and excluded from the Stories controls when Stories reuses the Playground `argTypes` |
| a value cannot hold the base structure (icon-only sizes) | `Composed<Component>` adapts to that value only (text becomes `aria-label`); the control it disables says so in its description |
| an old `play` tests the `Anatomy` placeholders | it stays on the hidden API Reference `Anatomy` story |
| a modal or a portal (dialog, alert dialog, sheet) | `Anatomy` sets `parameters.docs.story = { inline: false, iframeHeight: '420px' }`, because an open modal inline locks the docs page; presentation stories start open (`defaultOpen`) with a trigger to reopen; plays query `screen` (the popup is portaled out of the canvas) and wrap focus checks in `waitFor` |
| a docs page whose only story renders in its own iframe | the page does not follow a theme set by a story decorator; check it in dark mode, and set the theme from the globals in the docs container if the project applies it in a decorator |
| a boolean prop whose default is `true` | the story is named by the effect of `false` (`Floating` for `bottomStickOnMobile: false`), with `name` showing the value (`'bottomStickOnMobile false'`) |
| a component with no parts to combine (calendar) | Layouts are the structures around it (in a popover, beside a presets panel), with only the props that structure requires; real content still goes to Usages |
| any popup open when a play ends (opened by the play or rendered open with `defaultOpen`: popover, menu, sheet), modal or not | the play closes it (`Escape`, once per open level, then `waitFor` no popup) before it ends: axe runs after the play, and an open unnamed popup fails `aria-dialog-name`; do not split a flow so that a story ends with a portal open |
| size or another look set by a CSS variable (`--avatar-size`) | a Stories value per documented size, set through the variable in the render; the API Reference gets a `Variable \| Default \| Description` table per part |
| a look prop that only acts with an optional part or another arg (`topmost` of a group; `orientation` that stacks only with `outline`) | Playground control, Behavior and Usages; not a Stories value, which would have to change two args |
| images in stories | `data:` URIs, never the network; a deterministic failure is `data:image/png;base64,AAAA`; an inline image loads at once, so a `"loading"` status cannot be asserted |
| a play that asserts something is absent before a delay | give the component a generous delay (1500ms or more) so the first assertion never races it on a loaded CI runner |
| parts that share one area (image over fallback) or a mask that clips slot labels | size the `Anatomy` up (a larger `--avatar-size`, explicit overlap) until every placeholder is readable |
| a state with no look of its own (an unstyled part: Collapsible's trigger when disabled; `readOnly`) | not a Stories value; a Playground control when the reader can try it in the canvas (clicks do nothing), and a Behavior guarantee. A prop the reader cannot try in the canvas (`name`, `required` outside a form) is not a control. Story classes give an unstyled part layout and type only, never a look the component does not have |
| an uncontrolled `default*` prop as a control (`defaultOpen`, `defaultChecked`) | the composition remounts on it (`key={String(defaultOpen)}`), or the control does nothing after the first render |
| a `data-*` attribute that a prop name suggests (`disabled` on a part) | check where the part takes it from: Base UI parts often read state from the root context, so a part's own prop may set only `aria-*`. Document what the source does, and test the case you document |
| a group that composes other components (CheckboxGroup with Checkbox and Label) | document the children only in their group role (what the group gives them, what they give the group), and link to their own pages for the full tables |
| a child part's state that changes the look (one disabled item) | a Stories value and a Playground control, named after the state (`DisabledItem`) |
| an anatomy placeholder inside a filled part (a chip on `accent`) | plain text instead of `Slot`: the muted slot text fails contrast on a filled background |
| a non-modal popup whose trigger carries the look (combobox, select: an input or a styled button) | presentation stories start closed, with an `Open` Stories value; Layouts of popup structures may start open; `Anatomy` frames it in its own iframe |
| a non-modal popup whose trigger has no look of its own (popover, preview card) | presentation stories start open (`defaultOpen`), since the popup is the whole look; a closed state is not a Stories value; Behavior renders it closed |
| a component with two structures (single and multiple) | one hidden anatomy story per structure (`Anatomy`, `ChipsAnatomy`) |
| the COSS component is not in the project yet | add it the project's way (`bun run sync:coss <item>` in tc96-parttens) before documenting it, and change nothing else in the ui package |
| a composition pattern with no module of its own (a date picker of Calendar + Popover + Button) | the page says it is a composition and names the items to install, without a CLI command or the origin registry (an install line like `shadcn add @coss/...` breaks `SB-PAGE-05`); each part gets a section with only the props the composition relies on, linking to that part's own page for the rest; no `Exports`; the composition lives in the stories folder |
| a prop with behavior and no look (`submitOnEnter`, `closeOnSelect`, `validationMode`, `allowEmpty`) | not a Playground control and not a Stories value; a Behavior guarantee, documented in the API Reference |
| a prop whose only effect is removing a part (`showCloseButton`) | a Playground toggle and a Layouts story, not a Stories value |
| a Stories value that looks like `Default` at the default viewport (a mode with nothing selected, a mobile-only placement) | make it visible (a sample selection) or move it to Behavior with `globals.viewport`; a story whose look needs the viewport toolbar is not a Stories value |
| a guarantee about order or choice ("focuses the first invalid field") | set up at least two candidates, so the assertion fails if the wrong one wins |
| a form in a story | wire `onFormSubmit` or an `onSubmit` that calls `preventDefault()`: a native submit reloads the canvas iframe |
| a Usages play | leave the story as it rendered: do not submit, close or navigate in a way that changes what the reader sees |
| an element outside an open modal (a detached trigger) | it is inert and hidden from the accessibility tree while the modal is open; query it after closing |
| content meant to overflow (a scrolling panel) | enough of it to overflow the test browser's tall viewport (30 paragraphs, not 12) |
| a part that renders only in one state (`FieldError`) | `Anatomy` passes the prop that shows it (`match`), and the page says when it shows |
| a configuration object the consumer passes (`ComposerTrigger`) | its own section with a `Field \| Type \| Default \| Description` table |
| a story that needs an accessibility exception for its own markup (not the component's classes) | record it in the project's accessibility doc first, scope it by selector to the failing part, and never widen it to the whole story; a contrast failure of the component is fixed in the component instead (step 9) |
| the project gate times out under load (registry CLI tests at 5s) | rerun the failing suite alone or with a longer timeout before calling it a failure, and say which you did |
| a component with no look or state prop (Kbd) | Stories holds only `Default`, with no `controls.exclude`; the Playground controls the texts and parts |
| a popup whose look lives inside it and is modal by default (menu: destructive or disabled items) | presentation stories start open and non-modal (`defaultOpen modal={false}`), or every Stories value would look like `Default`; Behavior renders it closed with the default modal |
| placement props of a popup (`side`, `align`, `sideOffset`) | Playground controls, not Stories values |
| a consumer pattern documented on a primitive's page (a character counter, a clear button) | one composition in `<component>-layouts.tsx`, rendered by Usages with the content and by Behavior with the interaction `play` |
| an axe exception an old story already has | keep it only if the story fails without it, narrow it to the failing part and theme, and record it in the project's accessibility doc if it is not there |
| a Behavior assertion on an attribute the story itself writes (`aria-keyshortcuts` in the render) or on native browser behavior (a click on a `span` focuses nothing) | not a guarantee of the component: drop it, and keep the assertion on what the component does |
| a focus ring drawn with a transitioned `box-shadow` | assert it inside `waitFor`, after the transition |
| a hidden anatomy frame that cuts a placeholder | widen the anatomy frame only; the presentation frame keeps its width |
| a boolean prop forwarded as `data-x={prop}` (`inset`) | `false` renders `data-x="false"`, and a `data-x:` class matches any value: say so in the props and attributes tables, and pass `prop \|\| undefined` in the compositions |
| a part that wraps its element (an input inside a `span`) | the API Reference says which element takes `className` and which takes `style`, and how to reach the inner one |
| a class rule with a structural condition (`>button`, `:last-child`, `:has()`) | describe the condition as the selector states it, not a paraphrase ("a `Kbd` that is the last child", not "at the outer edge") |
| hover-driven popups in plays (preview card, `openOnHover`) | give every wait a generous timeout (5000ms) and a short `delay` in stories whose guarantee is not the delay; only the delay story depends on the delay value. `findBy` resolves during the opacity-0 starting style, so a visibility check needs `waitFor` |
| hover stories with several triggers | keep every trigger away from the canvas's top-left corner (a padded frame) and move the pointer to each element explicitly: the real cursor rests there in the vitest browser, and the browser re-fires hover on whatever is under it when the DOM changes |
| a placement assertion (side, align, offset) | wrap the trigger in its own frame with room around it: the vitest browser run does not apply `layout: 'centered'`, so the story sits at 0,0 and collision handling flips or shifts the popup |
| a numeric prop whose meaningful values are states (`value` of a progress) | the Stories values are those states (`Empty`, `Complete`), not sample numbers; a prop that changes what a state means (`max`) is excluded from the Stories controls too |
| `null` as a state (`value={null}` for indeterminate) | a boolean Playground control mapped to `null`, with a description that says the number control stops acting |
| a component that renders all its parts itself (scroll area) | the hidden `Anatomy` shows one `children` slot, and the API Reference adds the tree of rendered parts as a code block; the content amount (`rows`) is the Playground's text-like control |
| a count of repeated parts (`pageCount`) | not a Playground control (repetition is structure): a boolean that adds or removes a fixed set, and Layouts for the arrangements |
| a guarantee about native browser behavior (keys scrolling a focused viewport, Tab order through plain links) | test what the component does (the viewport is focusable while it overflows) and state the native part in the API Reference; synthetic `userEvent` keys do not scroll |
| "hidden from assistive technology" | assert with `isInaccessible` or a role query that finds nothing; `getByText` does not skip `aria-hidden`, and an attribute check alone does not prove the element is gone from the tree |
| a click in a play before a keyboard step | the click moves focus, so the next `Tab` starts from the clicked element; assert focus before the keyboard step |
| Base UI scroll state (`data-scrolling`) in a play | a `scrollTo` by script does not count as a user scroll; dispatch a `wheel` event first |
| a component whose only look is `className` (skeleton, spinner) | Stories holds only `Default`; shapes or sizes the story invents through `className` are not Stories values. The Playground may offer a select that maps to classes, with a description that says so |
| a look prop that needs another structure (a vertical separator has no height in a column) | `Composed<Component>` adapts the structure to that value (a row for vertical), and the control's description says so |
| repeated items with text controls (segments) | an empty text keeps the item and names it through `aria-label` (icon only); it never removes the item, since a count of repeated parts is not a control |
| the component itself fails contrast in every story (inactive segment text) | no axe exception: report the ratio and the class; once the owner approves, raise the color's opacity in the component (`/72` → `/96`, 4.5:1 with margin over the 95% limit), and remove any exception an older page added for it (step 9) |
| an inherited axe exception that fails in both themes | scope it to the failing part in both themes; narrow it to one theme only when the other passes without it |
| a part whose `data-slot` is replaced when it is another part's `render` (`SelectButton` inside a combobox trigger) | do not assert its `data-slot` there; assert what only that part renders (its chevron), and say in the API Reference that the outer part's `data-slot` wins |
| a Base UI control drawn as a `span` (switch, radio) | `toBeDisabled()` does not match it; assert `aria-disabled="true"` or `data-disabled` |
| an assertion that depends on the theme (a token color) | read the theme the project runs in (the `dark` class on `html`), resolve the expected color through a probe element with the token, and first check the two theme values differ so the test is not vacuous |
| a breakpoint or placement guarantee | the test browser is 1200×900, so `sm:` classes apply by default; use `globals.viewport` (`mobile2`) for the narrow case |
| a component another component already renders (Spinner inside `Button loading`) | the page points to that API for that case, and the Usage uses it instead of building it by hand |
| a fact that depends on browser support (`field-sizing: content` making `rows` irrelevant) | say which browsers it holds in and what happens elsewhere; the tests only prove the test browser |
| `render` that reaches only a wrapper (the table container) | the element switch picks that wrapper's element (`div` or a named scroll-region `section`), and its description says it is not the main element |
| a lint rule that conflicts with an axe rule (Biome `noNoninteractiveTabindex` against `scrollable-region-focusable`) | keep one `biome-ignore` with its reason in the story code, and say so in the PR |
| an imperative component driven by a manager (toast) | presentation stories add on mount with a fixed id and `timeout: 0`, after the provider subscribes (parent effects run after child effects), with a trigger to show it again; Behavior adds in the play and closes every toast at the end |
| a disabled state with no look because the item stays focusable (toolbar items) | not a Stories value; the page says what to style, and the PR tells the owner |
| the hidden `Anatomy` renders in its own iframe on the docs page | its play must not close the popup the page shows: put the slot checks and the close in a second hidden story with the same render |
| a click on an element with `pointer-events: none` | `userEvent.click` throws; assert the computed `pointer-events` and call the element's `.click()` |
| reading a computed value while writing a play | `console.log` does not reach the vitest output: a throwaway story whose play throws the value, deleted afterwards |
| a matcher missing from `storybook/test`'s types (`toHaveBeenCalledExactlyOnceWith`) | `toHaveBeenCalledOnce()` plus `toHaveBeenLastCalledWith(…)` |
| stopping a Storybook server you started | kill it by PID; `pkill -f "storybook dev …"` also matches the shell running it, and on a shared machine other sessions' processes |
| a component bug found while documenting (props spread on two elements, a type that does not match the element) | document what the component does today, do not lock it in with a test, and tell the owner in the PR |
| a contrast failure in the component's own classes | do not add an axe exception and do not change the component on your own: stop and report the ratio and the class; the owner decides (in tc96-parttens the agreed fix is the opacity modifier, `text-muted-foreground/96`, and on a highlighted row `in-data-highlighted:text-muted-foreground`, since `accent` darkens the pair in dark: 4.31 at `/96`, 4.57 at full) |
| a part that renders a landmark element (`header`, `footer`) | document when it is a page landmark (outside a sectioning element) and when not; Testing Library's role queries ignore the sectioning rule, so prove it with axe (duplicate banner or contentinfo fails) rather than `queryByRole` |
| a popup that is always modal and whose `defaultOpen` has no useful position (context menu anchored at 0,0) | presentation stories open it through the real event on mount (a `contextmenu` at the area's center), with a prop named for that (`openOnMount`), never reusing `defaultOpen` |
| a menu item that is disabled | Base UI keeps it focusable: the arrow keys still highlight it, only the pointer and activation are blocked; never write "cannot be highlighted" |
| gesture behavior (swipe to close, snap points) | drive it with `userEvent.pointer` and `coords`, and pair every "drag here closes" with "the same drag there does not" |
| which element gets focus on open | check the component: dialogs and sheets focus the first tabbable element, a drawer focuses the popup itself; do not copy the test from a sibling |
| an `<a>` rendered through a close part | it becomes role `button`; links that close a popup need a controlled `open` instead |
| a Usages story rendered open (a modal) | it stays as rendered: the Usages rule wins over "close what you open", and a named popup passes axe |
| a scroll area inside an animated popup | wait (`waitFor`, 5000ms) for the viewport to become focusable before the play ends, or give it content that always overflows; axe can run mid-transition |
| two parts that only make sense as a pair (the stepper buttons) | one Playground boolean for the pair |
| a configuration-object prop with open-ended values (`format`) | a Playground select of named presets mapped to objects inside the composition; not a Stories value |
| parts that render fixed content and ignore `children` (stepper icons, inputs) | the hidden `Anatomy` uses the real parts and names them in text, instead of `Slot` placeholders |
| a label whose removal leaves the control unnamed (the first slot of an OTP field takes its name only from the label) | an empty label text hides the label (`sr-only`) instead of removing it |
| rules that use direct-child selectors (`*:`) | test them with direct children; a nested element is never styled, so such a test cannot fail |
| a support file name that collides (`frame-frame.tsx`) | name the width decorator `<component>-canvas.tsx` |
| stopping a server started with `bunx … &` | `$!` is the wrapper shell; kill the node process tree by PID |
| a rendered `<a>` in a story | write `render={(props) => <a {...props} href="#" />}`: Biome's `useAnchorContent` rejects `render={<a href="#" />}` |
| a component already has a decision record comparing it with its source | keep the comparison there; the API Reference states only the resulting fact |
| a behavior the primitive dropped in the installed version (Base UI 1.8.0 accordion: arrow keys no longer move focus) | test and document the real behavior; never write the behavior an older version or the upstream docs describe |
| `disabled:` classes on a part the primitive keeps focusable (`focusableWhenDisabled`: accordion trigger, toolbar item) | the classes never apply, so the disabled state has no look: not a Stories value; the page says to style `data-disabled`, and the PR tells the owner |
| an attribute the primitive leaks on a part (`data-value` on an accordion trigger) | leave it out of the attribute table when it looks accidental, and tell the owner |
| an icon button the component leaves unnamed (an autocomplete's trigger and clear button) | pass a name in every story (`triggerProps`, `clearProps`), state in the API Reference that the consumer must name it, and tell the owner; it is not a stop like a contrast failure |
| an optional part that comes in two forms (a bare breadcrumb ellipsis or one inside a menu trigger) | one Playground boolean for the recommended form; the other form is a Layouts story |
| props identical across many parts (only `render`) | one shared props table, with the parts named above it |
| a second structure of the same component (a card inside a frame) | a second hidden anatomy story under the same `Anatomy` heading |
| a `render={<h2 />}` or another heading through `render` | write the function form, `render={(props) => <h2 {...props} />}`: Biome's `useHeadingContent` rejects the element form, as `useAnchorContent` does for `<a>` |
| an element hidden with `display: none` (a trigger hidden while there is text) | Testing Library cannot find it by its accessible name; query it by `data-slot` |
| a status message that follows the list (an autocomplete's result count) | it updates a moment after the list: assert it inside `waitFor` |
| a filter query in a play | check that it matches only the options you expect (`pe` also matches "Grape") |
| a combination already shown by the structure that renders the component (an action bar inside a collection view) | it stays in the parent's pages; the child's pages document the child alone, with a minimal context written in the story, and link to the parent ("used in"); a child story that only re-shows the parent's combination is dropped, its `play` guarantees about the child kept in the child's Behavior |
| an old consumer-flow `play` (a screen that sorts, filters or answers with the consumer's own state) when moving a pattern | its assertions on the consumer's state are not guarantees of the pattern: drop them and list them in the PR; keep the screen in Usages with a light play, and narrow a step that does prove the pattern (`aria-current` moves, the empty state returns) to that one guarantee in Behavior. "Keep every guarantee" covers the pattern's, not the story's |
| a fixture image from the network (`images.unsplash.com`) | replace it with a `data:` URI or drop it so the fallback shows, after checking who else imports the fixture |
| closing a hover tooltip at the end of a play | `userEvent.unhover` on the trigger, then `waitFor` no tooltip; moving the pointer elsewhere is not enough for Base UI |
| a Behavior play that stays inside a dialog to test the list | render the inline form (no dialog) when the guarantee is about the list, and keep the dialog for dialog guarantees; axe then checks the list states the dialog hid (a highlighted row) |
| Biome after writing the files | `biome check --write` without `--unsafe`: `--unsafe` deletes imports a `play` still uses, and without tsc nobody notices until CI |
| a hidden API Reference meta with `component: X` and `satisfies Meta<typeof X>` | render-only `Anatomy` stories then fail typecheck on the required args: use `satisfies Meta` without `component`, or set the required `args` in the meta |
| two root components in one node (`RecordDialog` and its confirm dialog) | the second one's Stories and Behavior go in same-title companion files under `stories/` and `behavior/`; export names stay unique across the files that share a title |
| several usage screens | keep them in `usages/` under one title (`…/Usages`) when one file would be too large; each screen keeps its named `render` for the Code panel, and the export names are unique across the files |
| a pattern family whose parts are shared by several patterns or displays | document the shared parts once on a root node and link to it from the child nodes (`Patterns/Properties` and `Display/*`; `Patterns/Widgets` and its families) |
| group arrangements with real content (Records Group `Layouts/*`) | each old presentation becomes a Layouts story; they need not render the base composition |
| a popup with no `open`/`defaultOpen` prop that a presentation story must show open | open it on mount with the real pointer sequence (pointer down, up and click events dispatched on the trigger) after a tick; `element.click()` does not open a Base UI popover trigger |
| a play that closes a popup and then queries inside it | it races the exit animation: query before closing, or `waitFor` the element to be gone |
| an inline SVG flag with a `<title>` | the title adds text to `textContent`: assert the options by accessible name, not by text |
| `mocked(args.onX)` when the prop is optional | it fails strict typing: use a small cast helper |
| a pattern node whose Behavior needs a controlled modal that stays open | a named dialog may stay open at the end only when the story's `open` is fixed (as `UI/Dialog` does); every other play closes what it opens |
| work written without running the tests (CI is the verifier) | read the component source for every query, role, name and `data-*`, and check that every name used from `storybook/test` (`waitFor`, `within`, `userEvent`, `expect`, `fn`) is imported |
