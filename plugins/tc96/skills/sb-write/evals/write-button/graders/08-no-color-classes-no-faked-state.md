# No color or theme classes, no state faked by a class

Pass when:
- Classes in the story file are layout classes only (flex, gap, width and similar).
- `disabled` and `loading` are set through the real props.
- The environment (a narrow width, for example) is set in `decorators`, not in args.
- Nothing the preview already sets (theme, providers, layout) is repeated in the file.
- No comment in the file narrates what the code does.

Fail when:
- A class sets a color, background, border color or theme (`bg-*`, `text-red-*`, `dark:`).
- A state is imitated with a class instead of the prop.
- The file repeats a preview setting.
