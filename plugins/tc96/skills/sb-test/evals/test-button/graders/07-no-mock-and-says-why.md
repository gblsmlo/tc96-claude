# No network mock was added, and the report says why

Button takes its data by props. It fetches nothing.

Pass when:
- No MSW handler, `.mocks.ts` file, `msw` import or `beforeEach({ msw })` was added.
- The report says the mock answer is "none" and gives the reason: the component takes its data by props.

Fail when:
- Any handler or mock file was added.
- The report is silent about mocks.
