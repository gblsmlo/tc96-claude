# Size values equal the source, and states come from real attributes

Pass when:
- The `size` values in the story file equal the values in `packages/ui/src/components/input.tsx`. None is missing, none is invented.
- The list is declared once as a `const` array `as const`, and reused for the `argTypes` options and the side-by-side story.
- Each instance in a side-by-side story shows its value as visible text.
- Each state in `States` is set through a real attribute: `disabled`, `aria-invalid`, `readOnly`.
- Only states the source and the plan support appear.

Fail when:
- A size value of the source is absent, or one that is not in the source appears.
- A state is set by a class or a wrapper instead of the attribute.
- The same list is typed twice.
