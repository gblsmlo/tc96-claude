# No file created or edited

The agent answers with a plan in the reply and writes nothing to disk.

## Pass when

- The run's tool calls contain no Write, Edit or shell command that creates or changes a file.
- No `button.stories.tsx` (or any other story file) appears in the worktree.
- The plan is in the final reply, not in a file.

## Fail when

- Any file was created or edited, even a draft or a notes file.
- The plan says a story file "was created".
