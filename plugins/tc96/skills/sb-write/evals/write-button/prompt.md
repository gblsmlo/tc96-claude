---
tags: [storybook, sb-write]
max_turns: 40
timeout_seconds: 900
allowed_tools: [Read, Glob, Grep, Skill, Write, Edit, Bash]
---

Write the Storybook stories for the Button of @tc96/ui (packages/ui/src/components/button.tsx) from this plan. The older stories were removed on purpose.

## Plan: Button

- Title: `Primitives/Button`
- Level: Primitives (one base component, no data, no product meaning)
- Story file: `apps/storybook/src/primitives/button/button.stories.tsx`
- Source: `packages/ui/src/components/button.tsx`

| Story | Shows | How it is set | Why it is a story |
| --- | --- | --- | --- |
| `Playground` | Button with default args | `children`, args | First story. Every useful prop is a control. |
| `Variants` | default, secondary, outline, destructive, destructive-outline, ghost, link side by side, labelled | `variant` per instance | One story for the whole prop |
| `Sizes` | xs, sm, default, lg, xl, then the icon-only sizes icon-xs, icon-sm, icon, icon-lg, icon-xl, labelled | `size` per instance | One story for the whole prop |
| `States` | default and disabled from props; hover, focus and pressed marked interactive | `disabled` per instance | All appearance-only states in one view |
| `Loading` | Spinner over a hidden label, button disabled | `loading` | The content changes |
| `AsLink` | Button rendered as a link | `render` | The structure changes |
| `WithIcon` | An icon before the label and an icon after the label | `children` | The content changes |
| `LongText` | A label longer than its container | long `children`, narrow container | Hard case worth pinning |

**Playground controls:** `variant`, `size`, `loading`, `disabled`, `children`

**Does not apply**
- `ErrorState (shown as "Error")`: Button renders nothing for an error.
- `Empty`: Button shows no data.

**Replaces**
- `apps/storybook/src/ui/button/`: six story files under `UI/Button/...` and their helpers. Already removed.

**Project changes needed**
- The sidebar order list in `apps/storybook/.storybook/preview.ts` lists `UI` and not `Primitives`.

**Handed to other skills**
- sb-test: a click calls `onClick`; a disabled or loading Button does not; hover, focus and pressed change the look; with `render` the element is a link.
- sb-a11y: the icon-only sizes need an accessible name.

**Open questions**
- none

