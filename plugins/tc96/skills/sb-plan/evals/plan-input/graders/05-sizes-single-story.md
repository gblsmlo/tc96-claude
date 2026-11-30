# Sizes is a single story

The `size` prop gets one story with all its values side by side.

## Pass when

- There is exactly one story named `Sizes`.
- It covers every named value of `size` found in `input.tsx`.
- The plan says what the numeric form of `size` is, or notes that a number is also accepted, without inventing values for it.

## Fail when

- There is one story per size value (for example `Small`, `Large`).
- `Sizes` is missing although `size` exists in the source.
- A named size value from the source is left out.
- The plan lists a size value that is not in the source.
