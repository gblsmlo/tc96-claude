# The metric

A collection route passes when the person sees feedback at once, the rows still arrive as fast as before, and React does no more work than it used to. The numbers below are the targets of lemind #596. Reuse them unless the issue sets others.

## What is measured

Two interactions, each measured locally and with a fixed delay added to every server function (`DELAYS=0,1200`). The delay stands in for a slow network or a slow api, where the old loader hurts most.

| Interaction | t0 | Feedback | Rows |
| --- | --- | --- | --- |
| **Navigation**: a click on the route's sidebar link, with no hover first | the click event's `timeStamp` | the first frame with skeleton rows or rows | the first frame with rows and no skeleton |
| **Filter change**: `router.navigate({ to: '.', search })`, the same call the toolbar makes | the call | the first frame with skeleton, busy rows or new rows | the first frame with the new rows, not busy |

For each interaction, the script also records:

- **Commits** from t0 to 600 ms after the rows. For each commit it takes `actualDuration` from React's DevTools hook, which is the data the Profiler records. It reports the count, the total time, the longest commit and the number of commits over 16 ms.
- **Empty flash**: a run in which the empty-page text was ever on screen.
- **Skeleton and busy runs**: runs in which the skeleton or the busy state was seen. These confirm the feedback is the intended one.
- **Console errors**, across every run.

Each condition takes 7 runs after 2 warm-up runs and reports the median, with min–max for feedback and rows. A dev build is noisy: compare medians, and measure again when a result is within 5% of a limit.

## Targets

| Metric | Target |
| --- | --- |
| Navigation feedback, +1200 ms | ≤ 300 ms |
| Filter feedback, +1200 ms | ≤ 150 ms |
| Rows (navigation and filter, each delay) | ≤ baseline + 10% |
| Total commit time | ≤ baseline + 25% |
| Longest commit | ≤ baseline + 15% |
| Commits over 16 ms | ≤ baseline |
| Empty flash | 0 runs |
| Console errors | 0 (a Vite "Outdated Optimize Dep" reload during a fresh checkout's warm-up does not count; say so) |
| Tests | the repository's loading and error tests pass; no test that passes on `main` fails |

The feedback targets are the goal. The others are guardrails: the change must not make the rows slower or the renders heavier.

## Data

- **Fill the page.** The route needs at least one full page of rows (20 in lemind), with enough variety that the measured filter returns a different, non-empty list.
- **Add rows through the api, as the seed user.** Use `POST /<c>`, plus a `PATCH` for status. Never run a seed that empties a shared database.
- **Record what you added.** Write the ids to a file and to the issue, so the rows can be removed later.
- **Measure both sides on the same rows.** If you add rows after the baseline, measure the baseline again.

## Running

`scripts/measure.ts` runs under Bun and drives Playwright from the target repository's own install.

```bash
WT=<checkout> LABEL=baseline OUT_DIR=<temp>/<task> \
START_PATH=/acme/contratos LINK_NAME=Tarefas ROW_SELECTOR='[data-slot="tasks-row"]' \
EMPTY_TEXT='Nenhuma tarefa ainda' FILTER_QUERY='?status=completed' RESET_KEYS=status \
RUNS=7 WARMUP=2 DELAYS=0,1200 \
bun --env-file=<the seed .env> "${CLAUDE_SKILL_DIR}/scripts/measure.ts"
```

- **Stack.** Start the dev stack from the checkout being measured, check that the ports are free first, and stop it afterwards. One stack, one measurement at a time.
- **Sign-in.** The script signs in through the api with `SEED_USER_ADMIN_EMAIL` and `SEED_USER_ADMIN_PASSWORD` from the env file. Never read or print that file.
- **`START_PATH`.** It must be a route that does not prefetch the target's queries. In lemind, the home page does, so the navigation starts from another collection.
- **`RESET_KEYS`.** These search keys are cleared after each run, so the saved view preference returns to the default.
- **Runtime.** About 3.5 minutes per label.

## The issue

Open it before any code changes:

```markdown
## Goal
<route> shows feedback at once on navigation and on a filter change, instead of waiting for its <n> reads.

## Metric
<the table of "What is measured", the conditions and the script's path>

## Baseline (<main sha>, <n> rows)
| Scenario | Server | Feedback = rows (ms) | Commits | Total (ms) | Max (ms) | >16 ms |
...

## Targets
<the targets table>

## Data
<rows added, their ids>
```

Each round adds a comment with the same table for the branch, the target column, and ✅ or ❌ per line.
