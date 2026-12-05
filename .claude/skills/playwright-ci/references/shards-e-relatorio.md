# Shards, the merged report, the required check and concurrency

> Rules: `PW-RUN-01`, `PW-RUN-06`, `PW-CI-03` to `PW-CI-06`, `PW-CI-09`, `PW-CI-11`. Body: [Playwright - Pipeline de CI](../../../referencias/playwright-pipeline-ci.md) § 4 to § 6.

## Config

```ts
const isCI = !!process.env.CI

export default defineConfig({
  fullyParallel: true,                                   // PW-RUN-01: --shard splits by test
  forbidOnly: isCI,
  retries: isCI ? 2 : 0,
  workers: isCI ? 2 : undefined,
  reporter: isCI ? [['blob'], ['github'], ['dot']] : [['list']],
  use: { trace: isCI ? 'on-first-retry' : 'off' },
  globalTimeout: isCI ? 25 * 60_000 : 0,                 // PW-CI-06: under the job's 30
})
```

A spec file that only skips on a project leaves that project through `testIgnore` (`PW-CI-11`): the shard counts it and the split goes uneven.

## The matrix

```yaml
  e2e:
    needs: plan
    if: needs.plan.outputs.shards != '[]'
    runs-on: ubuntu-24.04
    timeout-minutes: 30
    strategy:
      fail-fast: false
      matrix:
        include: ${{ fromJSON(needs.plan.outputs.shards) }}
    steps:
      - uses: actions/checkout@v6
        with: { persist-credentials: false }
      - uses: ./.github/actions/setup
        with: { browsers: '${{ matrix.engine }}' }
      - env:
          PLAYWRIGHT_BLOB_OUTPUT_NAME: report-${{ matrix.engine }}-${{ matrix.shard }}.zip
        run: bunx playwright test --project ${{ matrix.engine }} --shard=${{ matrix.shard }}/${{ matrix.shards }}
      - if: ${{ !cancelled() }}
        uses: actions/upload-artifact@v5
        with:
          name: blob-report-${{ matrix.engine }}-${{ matrix.shard }}
          path: blob-report
          retention-days: 3
```

Engines share shard numbers (`chromium 1/4`, `webkit 1/2`). The blob name carries the engine, or the download with `merge-multiple` overwrites one with the other (`PW-CI-04`).

## The merge and the summary

```yaml
  e2e-report:
    needs: e2e
    if: ${{ !cancelled() && needs.e2e.result != 'skipped' }}
    runs-on: ubuntu-24.04
    timeout-minutes: 10
    steps:
      - uses: actions/checkout@v6
        with: { persist-credentials: false }
      - uses: ./.github/actions/setup
      - uses: actions/download-artifact@v5
        with: { pattern: blob-report-*, path: all-blob-reports, merge-multiple: true }
      - env:
          PLAYWRIGHT_JSON_OUTPUT_NAME: results.json
        run: bunx playwright merge-reports --reporter html,json all-blob-reports
      - run: node scripts/report-summary.mjs results.json e2e
      - if: ${{ !cancelled() }}
        uses: actions/upload-artifact@v5
        with: { name: playwright-report, path: playwright-report, retention-days: 14 }
```

`${CLAUDE_SKILL_DIR}/scripts/report-summary.mjs` writes to `$GITHUB_STEP_SUMMARY`:
- the counts;
- the failed tests;
- the flaky tests;
- the five slowest spec files.

It also emits one `::warning` per flaky test on its spec line (`PW-CI-05`). Copy it into the project. The second argument is the spec directory from the repository root, so the annotation lands on the right file.

To fail the run on flaky tests instead of only reporting them, add `--fail-on-flaky-tests` to the test command.

## One required check

```yaml
  passed:
    name: CI passed
    if: always()
    needs: [plan, check, unit, affected, e2e, e2e-report]
    runs-on: ubuntu-24.04
    timeout-minutes: 2
    steps:
      - env:
          RESULTS: ${{ join(needs.*.result, ' ') }}
        run: |
          echo "$RESULTS"
          case " $RESULTS " in *" failure "* | *" cancelled "*) exit 1 ;; esac
```

The branch protection requires **`CI passed`** only (`PW-CI-03`). A job the tier skipped reports `skipped` and passes; `failure` and `cancelled` fail. Without `if: always()`, the aggregate is skipped when a dependency fails, and a skipped check does not block.

## Concurrency

```yaml
concurrency:
  group: ${{ github.workflow }}-ci-${{ github.event.pull_request.number || (github.event_name == 'push' && github.sha) || github.ref }}${{ github.event.action == 'labeled' && format('-label-{0}', github.event.label.name) || '' }}
  cancel-in-progress: true
```

| Event | Group key | Effect |
| --- | --- | --- |
| PR | PR number | a new push cancels the old run |
| push to main | the SHA | every push gets its own group; none cancels another (`PW-CI-09`) |
| label | PR number + label | the label's run never cancels the push's |
| called by a schedule | `github.workflow` is the caller's name | schedule and push never cancel each other |
