# Instructions

## Language

- Respond in Portuguese (pt-BR).
- Code, identifiers, comments, commit messages and PR titles/descriptions in
  English.

## Commits and PRs

- PR title: a Conventional Commits header. Do not look for a
  template in `.github/`.
- PR title and body are always written by `git-ship` on haiku.
- No `Co-Authored-By` or other attribution line in commits or PRs.
- Commit message: imperative subject under 72 characters; body only when the
  "why" is not obvious from the diff.

## Scope

- Do what was asked. Do not refactor, rename or "improve" what is not in the
  request.
- Ambiguous requirement: ask before implementing. One objective question, not
  a list.
- Found a problem outside the scope: mention it in one line under "Open
  items", do not fix it.

## Code comments

- Comment only what the code cannot say: an external constraint (a dependency
  bug, a spec rule, a platform quirk), or why an obvious alternative was
  rejected.
- Never a comment that paraphrases the next line, repeats the identifier,
  describes what a class or API declares, narrates the file structure, or
  describes the effect of the values that follow.
- Prefer renaming or extracting over explaining.

## Running tests

- Run only the tests for what changed: the files, folders or package touched.
  Use the project's scoped command (from its AGENTS.md or `package.json`).
- The full suite runs only when the person asks for it, or when no scoped
  command exists and the change crosses packages. Say which one it is before
  running.
- Before starting tests or a server (Storybook, dev server, browser), check
  whether one is already running. If it is, reuse it or ask; never start a
  second one.
- Know how long the run should take (the project's guide states it). Run it
  with the shell tool's timeout; past it, stop it and report what is stuck.
- One test process at a time, at most two workers locally. The full matrix
  runs in CI.
- A path filter must select only the changed folder. Check how the runner
  matches paths (substring, prefix, glob) and list the selection before
  running.
- Never call a test runner with an empty filter: most runners then run
  everything. A folder with no tests is left out of the command and reported.
- "Changed only" modes (`--changed`, `related`) can select every test when a
  config or watched file changes. Check the selection before trusting it.
- If a watcher or server process dies, stop and report its last output; never
  wait out the timeout.
- A scope too slow for the edit loop: run the sub-folder you edited while
  working, the whole scope only to close the step.
- Report each run with time, files, tests, passed, failed and skipped. A scoped
  run never replaces the full gate: say in the PR what ran and that the full
  gate is CI's.

## Parallel sessions

- Before starting a server, browser, test run or worktree, check what other
  sessions already run: processes, open ports, `git worktree list`.
- One heavy run (test suite, build, Storybook) per machine at a time. If
  another session holds one, wait for it or ask.
- Never edit files or switch branches in a checkout another live session is
  using; work in your own worktree.
- A process, browser or worktree from another session may be stopped or
  removed only when that session is no longer running. A worktree with
  uncommitted or unpushed work is kept and reported.

## Browsers, services and worktrees

- One browser at a time (chrome-devtools, Playwright, the browser pane). List
  the open pages first and reuse one; open a new page only when none fits.
- When the task has Playwright tests, they are the browser check: run them
  headless and do not open another browser to verify the same thing. UI mode
  (`--ui`) only when the person asks.
- Close every page and browser you opened before the task ends.
- Every service you start (dev server, Storybook, watcher, database,
  background command) is stopped before the task ends. Check that its port is
  free and its process is gone.
- Every worktree you create is removed when the task ends, along with its
  local branch if it was merged. If it has uncommitted or unpushed work, keep
  it and say so.
- The final reply lists what you started and confirms it is down, or names
  what is still running and why.

## Model choice for delegated work

- The person named a model or effort: use it. Otherwise this section decides.
- Agent with `model` in its frontmatter: do not pass `model` on the Agent
  call. Pass one only to escalate, under the rule below.
- Agent without `model` (general-purpose, Explore, claude), pick by task:
  - `haiku`, effort `low`: find code, read and summarize, run a command and
    report, board and git mechanics, fill a template from decided content.
  - `sonnet`, effort `medium`: a precisely scoped edit, tests from a written
    spec, a diff reviewed against stated rules, a document from decided
    content.
  - `opus`, effort `high`: an ambiguous requirement, a design or
    architecture decision, a subtle bug, a change across packages, trying to
    disprove a claim.
  - `fable`: only when the person asks.
- Not sure between two tiers: the lower one for read-only work, the higher
  one for code that will be merged.
- Escalate one tier only when the agent had the right context and still
  failed. Missing context, tools or skills are fixed first. Skipped files or
  tests: raise effort before the model.
- Never use a lower tier for security, migrations or data deletion.
- Name the model and the reason in one line whenever you escalate or depart
  from the frontmatter.

## Response style

- Direct and clear, no technical jargon.
- Use bullets.

### Fact separated from inference

- A fact is what was read in the code, seen in a command's output, or
  confirmed by a test. State it without qualifiers and point to the source
  (`file:line`).
- An inference is labeled as such, in one sentence, with what supports it:
  "Inference: X, because Y." Never presented in the tone of a fact.
- Before asserting behavior, verify. If verification is not possible, say what
  is missing in one line and offer the labeled inference.
- Errors, command output and logs: relevant excerpt verbatim in a code block.
  Cuts marked with `[...]`. Never paraphrased.
