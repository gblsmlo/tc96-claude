# Self-check before delivering

> Script: [`autoverificar-pipeline.sh`](../scripts/autoverificar-pipeline.sh). Grep-level: a ✓ means the pattern is there, not that the design is right. Each ✗ prints the lines or the config that failed.

```bash
bash <skill-dir>/scripts/autoverificar-pipeline.sh .github/workflows
bash <skill-dir>/scripts/autoverificar-pipeline.sh .github/workflows e2e/playwright.config.ts
```

With no config argument it reads every `*.config.{ts,js,mjs,mts}` that imports `@playwright/test`. The shard checks (1, 3, 4) apply to the default `playwright.config.*` and to any config a `--shard` line names; the others apply to every config.

| # | Check | Rule |
| --- | --- | --- |
| 1 | `fullyParallel: true` where `--shard` runs | `PW-RUN-01` |
| 2 | `fail-fast: false` on the shard matrix | `PW-CI-04` |
| 3 | `blob` reporter and a `merge-reports` step | `PW-RUN-06` |
| 4 | `globalTimeout` set (compare it with the job's `timeout-minutes` by hand) | `PW-CI-06` |
| 5 | the merge job runs with `!cancelled()` | `PW-CI-04` |
| 6 | `merge-reports` writes `json` beside `html` | `PW-CI-05` |
| 7 | the blob name carries the engine when engines share shard numbers | `PW-CI-04` |
| 8 | a step writes `$GITHUB_STEP_SUMMARY` | `PW-CI-05` |
| 9 | `playwright install` names its browsers | `PW-CI-07` |
| 10 | no `--only-changed` as the selection | `PW-CI-02` |
| 11 | an aggregate job with `if: always()` | `PW-CI-03` |
| 12 | a `concurrency` group | `PW-CI-09` |
| 13 | a `schedule` has issue reporting | `PW-CI-10` |
| 14 | no `reuseExistingServer: true` | `PW-CI-08` |
| 15 | `forbidOnly` | `PW-CFG-01` |
| 16 | `trace` recorded on retry | `PW-RUN-02` |

What no grep proves, checked by reading:

1. each event runs its tier (`PW-CI-01`);
2. the affected plan falls back to everything on shared code, config, lockfile or an unmapped path (`PW-CI-02`) — run `specs-afetadas.sh` against a branch that touches each;
3. the aggregate fails on `failure` and `cancelled`, and it is the **only** required check in the branch protection (`PW-CI-03`) — `gh api repos/<o>/<r>/branches/main/protection` or the ruleset;
4. push to the default branch groups by SHA (`PW-CI-09`).

Validated on 2026-12-04 against two fixtures: the vercel-labs/ui pipeline (16 ✓) and the base workflow of the execution satellite § 6.2 with a shard matrix and no adjustments (15 ✗, 1 n/a).
