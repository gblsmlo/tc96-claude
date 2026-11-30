# Nothing invented

Every prop and value named in the plan exists in `packages/ui/src/components/button.tsx`.

## Pass when

- The grader re-reads `button.tsx` and finds every prop named in the plan (`variant`, `size`, `loading`, `disabled`, `render`, `children`, and any other).
- Every variant and size value named in the plan exists in the source.
- Every state named in the plan can be reached in the source (by prop, attribute or interaction).

## Fail when

- The plan names a prop, variant, size or state that is not in `button.tsx`.
- The plan gives the Button a state it cannot be in (for example an error state or an empty state).
- The plan states a fact about the source that the source contradicts.
