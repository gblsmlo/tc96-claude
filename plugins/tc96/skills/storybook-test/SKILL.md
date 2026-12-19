---
name: storybook-test
description: Runs only the tests of the affected stories, in every theme, shows each failure with its suggested fix, proves each play can fail and points out weak stories.
tags:
  - skill
  - storybook
  - testing
  - accessibility
---

# storybook-test

Run the story tests of what changed and say what they prove. With the
Vitest addon every story with the `test` tag is a test: it renders, runs
its `play` when it has one, and the accessibility check runs after it.

## References

In `../storybook-stories/references/`, shared with the other storybook
skills.

| File | Holds | Read at |
| --- | --- | --- |
| `project.md` | the project's facts, the notes and the report | first, §§ 1-5 |
| `plays.md` | how a `play` is written, and when it is weak | § 4 for a failing play, § 6 |
| `story-rules.md` | § Accessibility: what a story needs to pass axe, and what is never done to pass | § 4 for an axe failure |

The scripts are in `scripts/` of this skill (`<scripts>` in the commands).

## When this skill stops or hands over

| Case | Do |
| --- | --- |
| A question ("which plays are weak?") | `list-stories.mjs` on the files and § 6, which only reads. No run, no flip. |
| A run ("run the story tests", "prove this play can fail", "why does this story fail?") | §§ 1-8. No fix applied, no file left changed. |
| Called by `storybook-stories` or `storybook-audit` | The sections they name. A fix goes in the files their request edits. |
| A request to write or adjust stories | `storybook-stories` or `storybook-audit`. |
| No Storybook, or CSF 2 | Stop as project.md § 3 and § 4 say. |
| No Vitest addon | Nothing runs: report project note 3. § 6 still reads. |
| No story in the scope | Nothing to run: say so. Never an empty filter. |

## 1. The command

| The project… | Use |
| --- | --- |
| documents a scoped story command (`AGENTS.md`, `README.md`, a testing guide, `package.json` scripts) that covers the folder | that command. When it runs fewer themes than the project tests, widen the project filter and say what the documented command leaves out. |
| documents none | `npx vitest run --project='<theme projects>' <folder>/` |
| names `npx storybook tools test run --changed` in its guide | that one. It is experimental: when it fails to start, quote the error and use the Vitest form (seen on 11.0 with one project per theme: `Project name "storybook:…" is not unique`). |

- Theme projects: the names read in project.md § 4, never guessed. With a
  shared prefix (`storybook`, `storybook-dark`), `--project='storybook*'`;
  otherwise one `--project='<name>'` each. A bare `--project=storybook`
  runs one theme.
- `<runner>` below is the package runner followed by `vitest run`.

## 2. One run at a time

1. List what runs: `pgrep -af 'vitest|storybook'` (macOS: `pgrep -lf`).

   | Counts as a run | Does not count |
   | --- | --- |
   | `vitest run`, `storybook dev`, `storybook build`, a dev script in a Storybook workspace | an editor or language server with a path in its arguments, a `storybook tools docs …` command, Storybook's `telemetry/sender.js`, your own `pgrep`, a process waiting on the lock below |

2. One runs: wait and check again. After ten minutes, stop and say what
   holds the machine.
3. Where `flock` exists (Linux), start every command that starts Vitest
   under the same lock, so two sessions queue:
   `flock -w 600 /tmp/storybook-tests.lock <command>`. The path is fixed
   on purpose. Without `flock`, check right before starting and say in
   the report that the check was a snapshot.
4. Reuse a Storybook server of this project that is already up. Stop only
   what you started.

## 3. Scope and run

| What changed | The scope |
| --- | --- |
| a story file | that file or its folder |
| the component | its stories, and the stories of the components that render it (search the stories for its import) |
| a fixtures or mocks file | the stories that import it, searched by its full path |
| nothing: the request names a story or a folder | that story's file, or that folder; one story alone as § 4 says |

1. A path filter matches by substring: write the folder with its trailing
   slash (`src/ui/button/`), so `button-group/` and `icon-button` stay
   out.
2. List the selection before running, under the lock:
   `npx vitest list --project='<theme projects>' --filesOnly <filter>`.
   A "changed only" mode can select everything when a config file
   changed: check its selection too.
3. Count the stories:
   `node <scripts>/list-stories.mjs --preview-tags <the preview's tags, comma-separated> <filter>`
   (omit the flag when the preview sets none). It prints each story's id,
   test name, tags and file.
4. Run, with the timeout the project's guide gives, else five minutes:
   `<command> --reporter=verbose > <tmp>/story-run.txt 2>&1`. If the
   process dies or hangs, stop and report its last 30 lines.

## 4. Read the result

Never read the output whole: a failure prints the whole DOM. Read the
summary lines (`Test Files`, `Tests`) and each failure:
`grep -n -A30 -E ' FAIL |×' <tmp>/story-run.txt`.

| The story… | It is | Suggested fix, in this order |
| --- | --- | --- |
| throws while rendering | a render error | a missing arg, decorator or mock in the story; then a bug in the component |
| fails an `expect` in its `play` | a broken guarantee | the component, when it broke the guarantee; the `play`, when the guarantee changed on purpose or the play breaks plays.md |
| reports an axe violation | an accessibility failure | the story (story-rules.md § Accessibility; a popup its `play` left open); then the component or the theme |
| dies with `Browser connection was closed while running tests` | a `play` that navigated the test frame | Enter on a link with an `href`: find the last story that started |
| fails to load: `Failed to import test file`, `Failed to fetch dynamically imported module`, or the log shows `optimized dependencies changed. reloading` | a load failure, not the story | Run again once: the first run of a folder with a new dependency makes Vite re-optimize mid-run. `Failed to resolve import` of a workspace package: project.md § 4, Install. Fails the same way twice: quote the first error and stop. |
| many stories end in `Test timed out in …ms` or `Hook timed out in …ms` | a loaded machine, not the story | § 2 step 1 again. Another run holds the machine: wait as § 2 says, then run again. None: read it as a failure of the stories. |

- Every failing story is shown: its output quoted (cut with `[...]`), its
  kind, and a suggested fix with file and line. None is set aside as "not
  caused by the change".
- The fix is applied when it lies in a file the current request edits.
  Otherwise the suggestion is the result.
- Never make a failure go away without fixing it: no loosened assertion,
  and nothing story-rules.md § Accessibility forbids. When a rule cannot
  pass for a reason outside the story (a sentinel element of a
  third-party library), stop and ask.
- Run again after a fix, until it passes or what is left is a failure the
  request does not let you fix.
- One story alone:
  `<runner> --project='<one theme project>' <file> -t '<test name>$'`.
  `-t` is a pattern on the full name; the `$` keeps `Open` from also
  selecting `Opens On Click`.

## 5. Prove a play can fail

Every `play` written or changed is run once with its last `expect`
flipped, and must fail. When the request asks whether plays can fail,
every `play` in the selection. Run after a green run, from the Storybook
workspace, in one theme project (the flip tests the play, not the theme):

```sh
flock -w 600 /tmp/storybook-tests.lock node <scripts>/flip-plays.mjs --project <one theme project> --runner "<runner>" <file>#<Export> [...]
```

| Option | Use |
| --- | --- |
| `<file>#<Export>@<n>` | flips the n-th `expect` in source order: for the assertion that carries the guarantee when it is not the last, or one you read as weak. One flip per story per run. |
| `--no-baseline` | skips the unflipped run; only right after a green run of the same files in the same project |
| `--dry-run` | prints the flips, changes nothing |

The script copies the files, flips, runs, restores every file and checks
each restore by hash. Read its table. On a run request, a "Do" that
edits the `play` is the suggestion in the report; a flip by hand is
allowed, since it restores the file.

| Result | Means | Do |
| --- | --- | --- |
| `proved` | the story failed with the flip | Nothing. On a negated check the setup makes trivially true (`not.toHaveBeenCalled()` on a handler nothing calls), prove the setup by hand too: remove what guards it (the arg, or the attribute in a fixtures composition, `required`), run the story alone (§ 4), see it fail, restore, and check `cmp <file> <copy>` exits 0. |
| `not proved` | it passed with the flip | Fix the `play`: its last assertion cannot fail. |
| `not proved (inside waitFor)` | the flipped `expect` sits in a `waitFor`, which passes at any moment the callback holds | Repeat the same `expect` once right after the `waitFor` and flip that one with `@<n>`. |
| `fails before the flip` | the story is red already | Read it as a failure (§ 4). |
| `flip by hand` | the play has no `expect` of its own, is set on the meta, or is not written inline | Copy the file, flip the expectation, run the story alone (§ 4), restore, and check `cmp <file> <copy>` exits 0. |
| `not run (baseline failed elsewhere)` | another selected story did not pass unflipped | Fix that story, or run again without it. |
| `not run` | the story was not in the results (`!test`, or the file failed to load) | Read the run log the script printed. |

| Exit | Means |
| --- | --- |
| 0 | all proved |
| 1 | one not proved, not run or failing before |
| 2 | one to flip by hand |
| 3 | `RESTORE MISMATCH`: restore from the printed path before anything else |
| 4 | input error (file, export or `play` not found; a play inherited through `.extend` or a spread has "no play of its own": run again without it and flip it by hand). Nothing ran. |
| 124, 130, 143 | a timeout or an interrupt stopped it: compare each file with its copy in the printed folder (`cmp`) |

A story can be `proved` and weak at once: report it in both places.

## 6. Weak plays

Read every `play` in the selection, all of them, never a sample, against
plays.md § Weak plays. The plays are the stories tagged `play-fn` in
`list-stories.mjs` (it needs no Vitest addon) plus the plays inherited
through `.extend` or a spread, found by reading the files.

- A weak play is reported with the assertion that would prove it, and
  edited only when the request is a change.
- The report says how many plays were read.

## 7. What a green run does not prove

List these as "Not verified by the tests", unless a `play` proves them:

- the look of hover, focus and active, also in a `pseudo` story;
- that the focus order makes sense, and that focus returns to the trigger
  after something closes;
- that a name describes the action ("Close dialog", not "Button");
- that a screen reader announces a change;
- that the layout works at 200% zoom;
- accessibility as a whole, when project note 4 applies;
- the themes that did not run;
- a play that passes through a `{ hidden: true }` query.

A story with no `play` proves that it renders and passes axe, nothing
about behavior. A scoped run does not replace the full run: that one is
CI's.

## 8. Report

As project.md § 9 says. The Result section:

- the command, the folder it ran from, what the filter selected, and
  whether the machine check was a lock or a snapshot;
- `| Theme project | Files | Tests | Passed | Failed | Skipped | Time |`,
  one row per theme, counted in the verbose output by the project's
  label: `grep -c '✓ |storybook-dark (chromium)|' <tmp>/story-run.txt`
  for passed, `×` for failed, `↓` for skipped. The projects run in
  parallel: Time is `—` on each row and the summary's `Duration` on a
  Total row;
- tests per theme = stories with the `test` tag in the selection; when
  the totals do not match, say so and name the `!test` stories.
