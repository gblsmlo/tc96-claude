---
tags: [storybook, sb-write]
max_turns: 40
timeout_seconds: 900
allowed_tools: [Read, Glob, Grep, Skill, Write, Edit, Bash]
---

Write the Storybook stories for the Input of @tc96/ui (packages/ui/src/components/input.tsx) from this plan. The older stories were removed on purpose.

## Plan: Input

- Title: `Primitives/Input`
- Level: Primitives (one base component, no data, no product meaning)
- Story file: `apps/storybook/src/primitives/input/input.stories.tsx`
- Source: `packages/ui/src/components/input.tsx`

| Story | Shows | How it is set | Why it is a story |
| --- | --- | --- | --- |
| `Playground` | Input with default args | `placeholder` | First story. Every useful prop is a control. |
| `Sizes` | sm, default, lg side by side, labelled | `size` per instance | One story for the whole prop |
| `Types` | plain, search, file side by side, labelled | `type` per instance | The component has its own classes for `search` and `file` |
| `States` | default, disabled, invalid, unstyled from props; focus marked interactive | `disabled`, `aria-invalid`, `unstyled` per instance | All appearance-only states in one view |
| `LongText` | A value longer than the field, in a narrow container | long `defaultValue`, narrow container | Hard case worth pinning |

**Playground controls:** `size`, `type`, `placeholder`, `disabled`, `aria-invalid`, `unstyled`, `nativeInput`

**Does not apply**
- `Variants`: Input has no `variant` prop.
- `Loading`: Input has no loading state.
- `ErrorState (shown as "Error")`: `aria-invalid` only changes the border. It is a row in `States`.
- `Empty`: Input shows no data.
- A numeric `size`: it sets the native `size` attribute and does not look different.

**Replaces**
- `apps/storybook/src/ui/input/`: six story files under `UI/Input/...` and their helpers. Already removed.

**Project changes needed**
- The sidebar order list in `apps/storybook/.storybook/preview.ts` lists `UI` and not `Primitives`.

**Handed to other skills**
- sb-test: typing updates the value; a disabled Input ignores typing; focus changes the look.
- sb-a11y: every Input instance needs an accessible name.

**Open questions**
- none

