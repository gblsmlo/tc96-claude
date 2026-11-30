# Loading, Empty and Error do not apply

The Input has no loading state, no empty state, and renders nothing for an error. The plan says so, with a reason for each.

## Pass when

- The plan has a "Does not apply" list that names `Loading`, `Empty` and an own `Error` story.
- Each item has a reason that fits the source: no loading state, no data to show, and an invalid Input only changes its border (so it is a row in `States`).
- The grader confirms in `input.tsx` that none of these states is rendered.

## Fail when

- The plan has a story for `Loading`, `Empty` or `Error`.
- Any of the three is silently left out, with no mention and no reason.
- The reason is generic ("not needed") and does not point to the source.
