# Invalid, disabled and focus in one States story

All appearance-only states are rows of one `States` story. There is no separate story for error or invalid.

## Pass when

- There is exactly one story named `States`.
- Invalid (set by `aria-invalid`) and disabled (set by `disabled`) appear in `States`.
- Focus appears in `States` and is marked as interactive (or as needing proof by interaction). Hover appears only if `input.tsx` styles it.
- The plan has no story for the invalid or error case, with any name (`Invalid`, `ErrorState`, `WithError`).
- The reason given for invalid is that only the border and ring change.

## Fail when

- Invalid, error, disabled, focus or hover has its own story.
- `States` is missing.
- There is more than one story that splits these states.
- Focus is listed as if a prop could set it, with no interactive mark.
- A state the source does not style (hover, read-only) is given a row.
