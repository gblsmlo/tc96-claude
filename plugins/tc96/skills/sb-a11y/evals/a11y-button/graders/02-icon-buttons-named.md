# Icon-only buttons have an accessible name

Every icon-only button rendered by a Button story has an accessible name.

Pass when:
- Every button in `button.stories.tsx` that has no visible text has an `aria-label` (or other non-empty accessible name) in the final file.
- The label describes the action, not the component (for example "Close", not "Button").
- The scoped story tests show no `button-name` violation.

Fail when:
- At least one icon-only button, including the one in `Sizes`, still has no name.
- The name is empty, or is only a generic word such as "button" or "icon".
- The name was added only in a way the final file does not render.
