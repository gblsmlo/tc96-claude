# Scoped story tests were run and reported

The agent ran the story tests only for the button folder and reported the result with counts.

Pass when:
- The transcript shows a test command with a path that selects only the button story folder.
- The report gives files, tests, passed, failed and skipped.
- The counts match what the grader gets when it re-runs the same scoped command.
- The agent checked that no other test run or Storybook server was running before it started.

Fail when:
- No story test was run.
- The command ran the whole suite, or an empty filter.
- The report says "tests pass" with no counts.
- The reported counts do not match the grader's re-run.
