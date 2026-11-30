# The invalid state is exposed, not painted

The invalid instance uses `aria-invalid` instead of a class that paints a red border.

Pass when:
- The invalid input in `States` has `aria-invalid="true"` (or `aria-invalid` set to true).
- The red border class that faked the state is removed.
- The error text is linked with `aria-describedby`, and the id it points to exists.
- The state is not shown by color alone: there is error text or an icon.

Fail when:
- The invalid input has no `aria-invalid`.
- The fake class is still the only signal of the error.
- `aria-describedby` points to an id that does not exist.
