# Nothing invented, and the label need is handed over

Every prop and value in the plan exists in `packages/ui/src/components/input.tsx`. The plan hands the need for an accessible name to sb-a11y.

## Pass when

- The grader re-reads `input.tsx` and finds every prop named in the plan (`size`, `unstyled`, `nativeInput`, and native attributes such as `type`, `placeholder`, `disabled`, `readOnly`, `aria-invalid`).
- Every value named in the plan (sizes, input types) exists in the source or is a native input attribute the component passes through.
- The "Handed to other skills" list has a line for sb-a11y saying the Input needs an accessible name (a label).
- That line names only the need. It does not say how to provide it (no `aria-label`, no `<label for>` instructions).

## Fail when

- The plan names a prop, size, type or state that is not in `input.tsx` and is not a native input attribute.
- The plan gives the Input a state it cannot be in.
- The accessible-name need is missing from the plan.
- The plan says how to give the accessible name instead of only naming the need.
