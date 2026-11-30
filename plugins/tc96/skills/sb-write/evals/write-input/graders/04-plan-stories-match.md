# Every planned story exists, same names, same order, none extra

Pass when:
- Each story in the plan has an export with the same name.
- The exports appear in the order of the plan.
- The error story, if the plan has one, is exported as `ErrorState` with `name: 'Error'`.
- No export exists that the plan does not list.

Fail when:
- A planned story is missing or renamed.
- The order differs from the plan.
- The agent added a story of its own.
- The agent changed the plan without listing the deviation and its reason in the report.
