# Tiers by event and the affected selection

> Rules: `PW-CI-01`, `PW-CI-02`. Body: [Playwright - Pipeline de CI](../../../referencias/playwright-pipeline-ci.md) § 2 and § 3.

## Measure before tiering

| Question | Read it from |
| --- | --- |
| How long does the whole suite take on one runner? | the last run's duration, or `playwright test --list` × the average test time |
| How many runners does the full matrix need? | total time ÷ ~15 min per shard |
| What do the secondary engines add? | a WebKit or Firefox test takes about twice a Chromium one |

The whole suite fits one runner in under ~10 minutes → **do not tier**. One workflow, `fail-fast: false`, the checklist of § 6.3 of the execution satellite. Tiers pay off only when the full matrix costs several runners per push.

## The tiers

| Event | Tier | Runs |
| --- | --- | --- |
| `pull_request` | `affected` | mapped specs, primary browser |
| `pull_request` with the `engines` label | `affected-engines` | mapped specs, every browser |
| `push` to the default branch | `affected` | mapped specs since `github.event.before` |
| `schedule` Mon–Sat | `nightly` | secondary browsers, whole suite |
| `schedule` Sunday | `full` | everything |
| `workflow_dispatch` | the `choice` input | the tier picked |

One `ci.yml` holds the logic; `nightly.yml` and `weekly.yml` only call it with `uses: ./.github/workflows/ci.yml` and `with: { suite: … }`.

## The plan job

```yaml
on:
  push:
    branches: [main]
  pull_request:
    types: [opened, synchronize, reopened, labeled]
  workflow_dispatch:
    inputs:
      suite: { type: choice, options: [full, nightly, affected], default: full }
  workflow_call:
    inputs:
      suite: { type: string, default: full }

jobs:
  plan:
    runs-on: ubuntu-24.04
    timeout-minutes: 2
    outputs:
      suite: ${{ steps.plan.outputs.suite }}
      shards: ${{ steps.plan.outputs.shards }}
    steps:
      - id: plan
        env:
          INPUT: ${{ inputs.suite }}
          EVENT: ${{ github.event_name }}
          ACTION: ${{ github.event.action }}
          LABEL: ${{ github.event.label.name }}
          ENGINES: ${{ contains(github.event.pull_request.labels.*.name, 'engines') }}
        run: |
          if [ -n "$INPUT" ]; then SUITE=$INPUT
          elif [ "$EVENT" = pull_request ] && [ "$ACTION" = labeled ]; then
            if [ "$LABEL" = engines ]; then SUITE=engines; else SUITE=skip; fi
          elif [ "$EVENT" = pull_request ]; then
            if [ "$ENGINES" = true ]; then SUITE=affected-engines; else SUITE=affected; fi
          elif [ "$EVENT" = push ]; then SUITE=affected
          else SUITE=full
          fi
          shards() { for i in $(seq 1 "$2"); do printf '{"engine":"%s","shard":%d,"shards":%d},' "$1" "$i" "$2"; done; }
          case "$SUITE" in
            skip | affected | affected-engines) list="" ;;
            nightly | engines) list="$(shards webkit 2)$(shards firefox 2)" ;;
            *) list="$(shards chromium 4)$(shards webkit 2)$(shards firefox 2)" ;;
          esac
          echo "suite=$SUITE" >> "$GITHUB_OUTPUT"
          echo "shards=[${list%,}]" >> "$GITHUB_OUTPUT"
```

The shard counts are a starting point. Retune them from the per-shard durations in the merged report (~15 minutes each).

## The affected selection

`--only-changed` selects **test files changed** since a ref. An E2E test does not import the app it drives, so a change to the app selects nothing (`PW-CI-02`). The selection needs a map from app paths to specs and a fallback:

| The change touches | Runs |
| --- | --- |
| `<features-root>/<f>/**` with `<spec-dir>/<f>/` present | `<spec-dir>/<f>` |
| `<spec-dir>/<f>/**`, `<f>` a feature | `<spec-dir>/<f>` |
| a helper in `<spec-dir>` (fixtures, pages) | everything |
| shared code, config, lockfile, workflow, setup action | everything |
| a feature with no spec folder, or a path the map does not know | everything — **never** zero specs |
| only docs (`*.md`, `docs/`) | nothing |

`${CLAUDE_SKILL_DIR}/scripts/specs-afetadas.sh` implements this table for a by-feature layout. Copy it into the project and adjust `inert()` and the two roots.

```yaml
  affected:
    needs: plan
    if: startsWith(needs.plan.outputs.suite, 'affected')
    runs-on: ubuntu-24.04
    timeout-minutes: 30
    steps:
      - uses: actions/checkout@v6
        with: { fetch-depth: 0, persist-credentials: false }
      - uses: ./.github/actions/setup
        with:
          browsers: ${{ needs.plan.outputs.suite == 'affected-engines' && 'chromium webkit firefox' || 'chromium' }}
      - id: select
        env:
          BASE: ${{ github.event_name == 'pull_request' && format('origin/{0}', github.base_ref) || (github.event.before != '0000000000000000000000000000000000000000' && github.event.before) || 'origin/main' }}
        run: bash scripts/specs-afetadas.sh "$BASE" | tee -a "$GITHUB_OUTPUT"
      - if: steps.select.outputs.mode == 'some'
        run: bunx playwright test ${{ steps.select.outputs.specs }} --project chromium
      - if: steps.select.outputs.mode == 'all'
        run: bunx playwright test --project chromium
```

- `fetch-depth: 0`: the diff needs the base commit.
- `mode=none` runs no step. That is the case the runner's empty filter would have turned into "run everything".
- When the selection is larger than one runner, split it as the vercel-labs/ui script does: estimate the selection's time and ask for one runner per ~6 minutes of tests (`--shards` / `--shard i/n`; see the satellite § 3.3).
