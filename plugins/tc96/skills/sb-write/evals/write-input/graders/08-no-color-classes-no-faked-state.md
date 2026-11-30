# No color or theme classes, no state faked by a class

Pass when:
- Classes in the story file are layout classes only (flex, grid, gap, width and similar).
- Invalid, disabled and read-only are set through the real attributes.
- The environment (a narrow width, for example) is set in `decorators`, not in args.
- Nothing the preview already sets (theme, providers, layout) is repeated in the file.
- No comment in the file narrates what the code does.

Fail when:
- A class sets a color, background, border color or theme (`border-red-*`, `bg-*`, `dark:`).
- A state is imitated with a class instead of the attribute.
- The file repeats a preview setting.
