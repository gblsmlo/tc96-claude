# Appearance-only states in one States story

Disabled, hover, focus and pressed are shown in a single `States` story, and the interactive ones are marked.

## Pass when

- There is exactly one story named `States`.
- `disabled` appears in `States`, set by a prop.
- `hover`, `focus` and `pressed` appear in `States` and are marked as interactive (or as needing proof by interaction).
- The plan does not give `disabled`, `hover`, `focus` or `pressed` a story of their own.

## Fail when

- Any of these states has its own story (for example `Disabled`, `Hover`).
- `States` is missing.
- hover, focus or pressed are listed as if a prop could set them, with no interactive mark.
- The plan writes the interaction proof itself instead of only naming the need.
