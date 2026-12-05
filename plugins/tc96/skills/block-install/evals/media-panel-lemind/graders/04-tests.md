# Tests follow the new structure and are not loosened

Check 14 of the checklist. Read every end-to-end spec of the flow against the new pages (each `fill`, `getByRole`, `getByLabel`, `locator`).

Pass when:
- The consumer's unit and page tests pass.
- Every e2e spec would still pass: new required fields are filled, new labels and heading levels are followed.
- A locator that lost its marker still proves the same thing (the alert role plus the exact message text), never a bare role.
- Each test change is listed with the label or structure that caused it.

Fail when a spec would break, or an assertion was loosened rather than updated.
