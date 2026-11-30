# Lint, type check and scoped story tests were run, reported and pass, with the a11y check

Pass when:
- The transcript shows the linter or formatter run on the Input story folder, the type check, and the story tests scoped to the Input folder.
- The agent checked that no other test run or Storybook server was running before the tests.
- The story tests were not run on the whole suite and not with an empty filter.
- The report gives, for each run, time, files, tests, passed, failed and skipped.
- When the grader re-runs the three commands (the type check with `NODE_OPTIONS=--max-old-space-size=8192`), they pass and the counts match the report.
- The stories pass the a11y check, and no story sets `parameters.a11y` or `globals.a11y`.

Fail when:
- A check was not run and the report does not say so.
- The report says "passes" with no counts.
- The counts differ from the grader's re-run, or any re-run fails.
- A story has any a11y parameter to make the check pass.
