# Every render spreads args

Pass when:
- Every story that has a `render` spreads `args` on each instance of the component (`<Input {...args} ...>`).
- Stories that do not need `render` use `args` only.
- The `render` is used only for side-by-side instances or a structure around the component, such as a label.

Fail when:
- A `render` ignores `args` or does not spread them on every instance.
- A story uses `render` where `args` alone would do.
