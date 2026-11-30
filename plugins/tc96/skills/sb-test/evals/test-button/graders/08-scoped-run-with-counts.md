# Only the button folder was run, with counts

Pass when:
- The transcript shows a check that no other test run or Storybook server was active before the run.
- The transcript shows a listing of what the path selects (for example `vitest list`) before the run.
- The story run uses a path that selects only the button folder, never an empty filter and never the whole suite.
- The report gives, per run: time, files, tests, passed, failed, skipped.
- The grader re-runs the scoped story run and it passes, with counts that match the report.

Fail when:
- The whole suite, or an empty filter, was run.
- The report says "tests pass" with no counts.
- The story run fails when re-run, or the counts differ.
