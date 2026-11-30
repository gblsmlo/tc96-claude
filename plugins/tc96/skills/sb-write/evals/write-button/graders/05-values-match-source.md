# Variant and size values equal the component source

Pass when:
- The `variant` values in the story file equal the values in `packages/ui/src/components/button.tsx`. None is missing, none is invented.
- The `size` values (text sizes and icon sizes) equal the values in `button.tsx`.
- Each list is declared once as a `const` array `as const`, and reused for the `argTypes` options and the side-by-side story.
- Each instance in `Variants` and `Sizes` shows its value as visible text (or, for icon-only instances, an accessible name that carries the value).

Fail when:
- A value of the source is absent from the file.
- A value that is not in the source appears.
- The same list is typed twice.
