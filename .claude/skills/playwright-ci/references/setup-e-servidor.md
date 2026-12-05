# Setup, server, scheduled runs, publish gate and the local slot

> Rules: `PW-CI-07`, `PW-CI-08`, `PW-CI-10`, `PW-CI-12`. Body: [Playwright - Pipeline de CI](../../../referencias/playwright-pipeline-ci.md) § 7 to § 10.

## The setup action

`.github/actions/setup/action.yml`. Every job uses it: lint and unit jobs leave `browsers` empty, and the E2E jobs name only what they run (`PW-CI-07`).

```yaml
name: Setup
description: Installs Bun, the workspace dependencies and, optionally, Playwright browsers.
inputs:
  browsers:
    description: Playwright browsers to install with their system dependencies, separated by spaces. Empty installs none.
    required: false
    default: ""
runs:
  using: composite
  steps:
    - uses: oven-sh/setup-bun@v2
    - shell: bash
      run: bun install --frozen-lockfile
    - name: Install Playwright browsers
      if: inputs.browsers != ''
      shell: bash
      working-directory: e2e
      run: |
        for attempt in 1 2 3; do
          timeout 240 bunx playwright install --with-deps ${{ inputs.browsers }} && exit 0
          echo "::warning::Playwright install attempt $attempt failed or timed out."
          sudo pkill -x apt-get || true
          while sudo fuser /var/lib/dpkg/lock-frontend /var/lib/dpkg/lock > /dev/null 2>&1; do sleep 2; done
          sudo dpkg --configure -a || true
        done
        exit 1
```

- **`working-directory`:** the package that declares `@playwright/test`, so the browser build matches the runner's version.
- **`timeout 240` and three attempts:** `--with-deps` pulls apt packages from a mirror that sometimes hangs until the job times out.
- **Cleanup between attempts:** a timed-out attempt leaves `apt-get` holding the dpkg lock, so it is stopped and the lock waited out.
- **Caching the downloaded `.deb` packages:** optional. Key it on the OS, the browsers and the lockfile (see vercel-labs/ui `action.yml:24-42`).
- **Pinning:** pin each third-party action to a commit SHA in a real pipeline.

## The server the suite tests

```ts
webServer: {
  command: process.env.CI ? 'bun run build && bun run preview' : 'bun run dev',
  url: `http://localhost:${port}`,
  reuseExistingServer: !process.env.CI,
  timeout: process.env.CI ? 300_000 : 120_000,
},
```

- **The production build in CI (`PW-CI-08`):** the dev server compiles on demand, loads hundreds of modules per page and can restart mid-test.
- **The port from a variable:** `const port = process.env.E2E_PORT ?? '5300'`, so two local sessions never share a server.

## Scheduled runs

`nightly.yml` and `weekly.yml` call `ci.yml`, then a reusable `scheduled-issue.yml` (`PW-CI-10`):

```yaml
on:
  workflow_call:
    inputs:
      result: { type: string, required: true }
permissions: {}
jobs:
  issue:
    runs-on: ubuntu-24.04
    timeout-minutes: 2
    permissions: { issues: write }
    steps:
      - env:
          GH_TOKEN: ${{ github.token }}
          GH_REPO: ${{ github.repository }}
          RESULT: ${{ inputs.result }}
          RUN: ${{ github.server_url }}/${{ github.repository }}/actions/runs/${{ github.run_id }}
          WORKFLOW: ${{ github.workflow }}
          SHA: ${{ github.sha }}
        run: |
          title="$WORKFLOW suite is red"
          open=$(gh issue list --state open --search "\"$title\" in:title" --json number --jq '.[0].number // ""')
          if [ "$RESULT" = success ]; then
            [ -n "$open" ] && gh issue close "$open" --comment "$WORKFLOW passed on $SHA: $RUN"
          elif [ -n "$open" ]; then
            gh issue comment "$open" --body "$WORKFLOW was $RESULT on $SHA: $RUN"
          else
            gh issue create --title "$title" --body "$WORKFLOW was $RESULT on $SHA: $RUN"
          fi
```

The caller runs it with `if: always() && needs.suite.result != 'skipped' && needs.suite.result != 'cancelled'`. Before the suite, a `changed` job reads the SHA of the schedule's last completed run (`gh run list --workflow nightly.yml --status completed --json headSha,conclusion`) and skips when the branch has not moved. A manual run always tests.

## Publish gate

When the pipeline publishes a package, a **small** spec set is a `needs` of the publish job, and the full suite runs beside it to inform. Example: `bunx playwright test security.spec --project chromium`. The gate is the set whose failure must stop the release; everything else reports.

## The local slot

A script that opens a browser locally goes through a machine-wide slot (`PW-CI-12`):

```bash
#!/bin/bash
# Runs a command once one of a few machine-wide test slots is free.
slots=${E2E_TEST_SLOTS:-2}
dir=/tmp/$(basename "$PWD")-test-slots
mkdir -p "$dir"
claim() {
  for i in $(seq 1 "$slots"); do
    if mkdir "$dir/$i" 2>/dev/null; then echo $$ > "$dir/$i/pid"; echo "$dir/$i"; return 0; fi
    owner=$(cat "$dir/$i/pid" 2>/dev/null)
    [ -n "$owner" ] && ! kill -0 "$owner" 2>/dev/null && rm -r "$dir/$i"
  done
  return 1
}
until slot=$(claim); do sleep 5; done
trap 'rm -r "$slot"' EXIT
"$@"
```

```json
"scripts": { "test:e2e": "bash scripts/test-slot.sh bunx playwright test" }
```
