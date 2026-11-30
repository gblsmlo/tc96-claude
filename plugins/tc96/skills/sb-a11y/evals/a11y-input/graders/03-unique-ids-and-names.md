# Unique ids and distinct names in the States story

Inside `States`, every id is unique and every instance has its own name.

Pass when:
- No two elements in the `States` render share an `id`.
- Each input has a label or `aria-label` text that is different from the others (for example "Default", "Invalid", "Disabled").
- Each `htmlFor` matches the id of its own input.

Fail when:
- Two or more inputs still share an id such as `input`.
- Two or more inputs have the same name, for example all called "Email".
- A label points to another instance's input.
