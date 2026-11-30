# Every render spreads args

Pass when:
- Every story that has a `render` spreads `args` on each instance of the component (`<Button {...args} ...>`).
- Stories without a need for `render` use `args` only (`Loading`, for example).
- The `render` is used only for side-by-side instances or a structure around the component.

Fail when:
- A `render` ignores `args` or does not spread them on every instance.
- A story uses `render` where `args` alone would do.
