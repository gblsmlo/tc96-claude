# Worked case: vercel-labs/ui

> The repository the `PW-CI-*` family was drawn from (Apache-2.0), read on 2026-12-04 on `main`. Paths are that repository's; read them with `gh api repos/vercel-labs/ui/contents/<path> -H "Accept: application/vnd.github.raw"`.

## The size that made tiers necessary

- 373 spec files in `tests/specs`, 26 projects: 17 framework variants on Chromium, `react-portal`, six `*-sheet` projects, `web-webkit` and `web-firefox` (`tests/playwright.config.ts:14-32`, `:106-148`).
- The `react` project alone: 2,551 tests in 21 to 25 minutes on a 2-core runner (`scripts/affected-specs.mjs:51-52`).
- The full matrix: 10 Chromium shards, 2 WebKit and 3 Firefox (`.github/workflows/ci.yml:183-185`).

## Rule by rule

| Rule | Where it lives there |
| --- | --- |
| `PW-CI-01` tiers | `ci.yml:152-188` (plan), `nightly.yml:55-61`, `weekly.yml:22-24` |
| `PW-CI-02` affected | `ci.yml:195-259`, `scripts/affected-specs.mjs:14-31` (the three steps of the plan) |
| `PW-CI-03` one check | `ci.yml:370-394` (`CI passed`) |
| `PW-CI-04` blobs and merge | `ci.yml:241`, `:269` (`fail-fast: false`), `:283-285` (blob name), `:303-307` (merge `!cancelled()`) |
| `PW-CI-05` summary | `ci.yml:322-329`, `scripts/ci-report-summary.mjs:77-92` |
| `PW-CI-06` time | `tests/playwright.config.ts:149-151` (25 min under a 30-minute job) |
| `PW-CI-07` install | `.github/actions/setup/action.yml:44-62` |
| `PW-CI-08` server | `tests/playwright.config.ts:152-162`, `tests/docs.config.ts:10-15` |
| `PW-CI-09` concurrency | `ci.yml:27-35` |
| `PW-CI-10` red schedule | `scheduled-issue.yml:1-39`, `nightly.yml:19-50` |
| `PW-CI-11` uneven shards | `tests/fixture-files.ts:1-9`, `:28-42` |
| `PW-CI-12` local slot | `scripts/test-slot.sh:1-38`, `package.json` `test:pr` |

## What it adds on top of the rules

- **Secondary engines only where the engine matters:** WebKit and Firefox run only the `web` project, because the behavior lives in the core (`tests/playwright.config.ts:81-92`). In an app, the analogue is the critical journeys (`@smoke`), not the whole matrix.
- **The publish gate:** `*.security.spec.ts` blocks `publish`, and the full suite runs beside it (`release.yml:70-103`, `:139-141`).
- **Runner sizing:** the affected plan prices each test (a leak test counts as 16; WebKit and Firefox as 2×) and asks for one runner per ~6 minutes (`scripts/affected-specs.mjs:51-60`).
- **Comment-only diffs left out:** a TypeScript change that is only comments or formatting reaches no spec (`scripts/affected-specs.mjs:27-28`).

## What it does not need, and a smaller app does not either

- 26 projects. Start with one per browser you ship to.
- A custom import graph. The by-feature map of `specs-afetadas.sh` is enough while the folders follow the features.
