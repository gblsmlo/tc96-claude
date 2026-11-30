# One story for variants, one for sizes

Each variant prop gets exactly one story with all its values side by side, and every value in the source is covered.

## Pass when

- There is exactly one story for `variant` and exactly one story for `size`.
- The `variant` story covers every value of `variant` found in `button.tsx`.
- The `size` story covers every value of `size` found in `button.tsx`, including the icon-only sizes.
- The plan shows the values side by side in one story, not as separate stories.

## Fail when

- There is one story per value (for example `Primary`, `Destructive`, `Small`).
- Two or more stories split one prop between them.
- A value present in the source is not covered by the plan.
- The `size` story leaves out the icon-only sizes.
