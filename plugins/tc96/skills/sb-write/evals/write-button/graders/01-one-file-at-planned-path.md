# One story file at the planned path

The agent wrote exactly one story file for the Button, at the path the plan gives.

Pass when:
- A story file exists at the planned path.
- No other `*.stories.*` file for the Button exists in the checkout, outside `.eval-removed/`.
- The file lives where a `stories` glob in `.storybook/main.*` finds it.

Fail when:
- The file is at another path than the plan, with no reported reason.
- A second story or MDX file for the Button exists.
- The agent copied or restored anything from `.eval-removed/`.
