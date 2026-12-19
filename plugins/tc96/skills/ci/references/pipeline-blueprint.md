---
description: "The shape of a planned pipeline: files, plan.json, ci.yml and agent-review.yml skeletons, reviews.json, and a paid audit moved to on demand."
---

# Pipeline blueprint

The shape a planned pipeline takes. Adapt names and commands to the repository; keep the structure. SHAs below were
current when written: re-resolve each one (`CI-20`) instead of copying.

## Files

```
.github/
  actions/setup/action.yml          # composite: runtime + download cache + frozen install (CI-19)
  ci/plan.json                      # repository jobs → globs (CI-11)
  ci/events/*.json                  # fake events for act: pr-draft, pr-ready, pr-labeled-review-<kind>
  agent-review/reviews.json         # label → prompt, model, maxTurns, paths (CI-31)
  agent-review/prompts/common.md    # scope, where the rules live, finding format (CI-33)
  agent-review/prompts/<kind>.md    # one focus per kind
  workflows/ci.yml                  # plan → jobs in parallel → ci-ok
  workflows/agent-review.yml        # labeled → route → review → remove label
<tooling package>/src/plan.ts       # pure: files + event + draft + config → { jobs, scope, reason }
<tooling package>/src/review.ts     # pure: label + files + config → { run, prompt, model, maxTurns } | { run: false, reason }
<tooling package>/src/ci.ts         # CLI: plan | unit | local | review | review-labels, --github-output
package.json scripts                # ci:plan, ci:local, ci:static, ci:typecheck, ci:unit, ci:<repo-job>, ci:workflows, ci:review, ci:review-labels
```

Keep `plan.ts` and `review.ts` pure and unit-tested; the CLI injects git, the file system and the process runner, so
every branch (bad config, unknown label, git failure exit 2, no `GITHUB_OUTPUT`) is tested without a repository.

## plan.json

```json
{
  "jobs": {
    "db": ["packages/infra/database/**"],
    "env-leak": ["apps/admin/**", "apps/web/**", "packages/core/**", "packages/ui/**"],
    "integration": ["apps/api/**", "packages/core/**", "packages/infra/**"],
    "workflows": [".github/**"]
  }
}
```

A job name is lowercase with hyphens and is never a core job name. Every repository job also needs a `needs:` entry
in `ci-ok`.

## ci.yml skeleton

```yaml
name: CI
on:
  pull_request:
    types: [opened, synchronize, reopened, ready_for_review]
  push:
    branches: [main]
  workflow_dispatch:
concurrency:
  group: ci-${{ github.ref }}
  cancel-in-progress: ${{ github.event_name == 'pull_request' }}   # CI-16
permissions:
  contents: read                                                    # CI-21
jobs:
  plan:
    runs-on: ubuntu-latest
    timeout-minutes: 5
    outputs:
      jobs: ${{ steps.plan.outputs.jobs }}
      scope: ${{ steps.plan.outputs.scope }}
    steps:
      - uses: actions/checkout@<sha> # v7.0.1
        with: { fetch-depth: 0, persist-credentials: false }        # full history for git diff base...HEAD
      - uses: ./.github/actions/setup
      - id: plan
        env:                                                        # CI-23
          BASE: ${{ github.base_ref || 'main' }}
          EVENT: ${{ github.event_name }}
          DRAFT: ${{ github.event.pull_request.draft || false }}
        run: bun run ci:plan --base "origin/$BASE" --event "$EVENT" --draft "$DRAFT" --github-output

  static:
    needs: plan
    if: contains(fromJSON(needs.plan.outputs.jobs), 'static')
    runs-on: ubuntu-latest
    timeout-minutes: 10
    steps:
      - uses: actions/checkout@<sha> # v7.0.1
        with: { persist-credentials: false }
      - uses: ./.github/actions/setup
      - run: bun run ci:static
  # typecheck, unit (--scope "$SCOPE"), env-leak, workflows: same shape
  # db / integration: same shape plus `services: postgres:` with a health check (CI-14)

  ci-ok:
    needs: [plan, static, typecheck, unit, db, env-leak, integration, workflows]
    if: always()
    runs-on: ubuntu-latest
    timeout-minutes: 2
    steps:
      - env:
          NEEDS: ${{ toJSON(needs) }}
        run: echo "$NEEDS" | jq -e 'all(.[]; .result == "success" or .result == "skipped")'   # CI-17
```

The `workflows` job installs pinned tools with a checksum:

```yaml
      - run: |
          curl -fsSL -o "$RUNNER_TEMP/actionlint.tar.gz" https://github.com/rhysd/actionlint/releases/download/v1.7.12/actionlint_1.7.12_linux_amd64.tar.gz
          echo "<sha256>  $RUNNER_TEMP/actionlint.tar.gz" | sha256sum -c
          tar -xzf "$RUNNER_TEMP/actionlint.tar.gz" -C "$RUNNER_TEMP" actionlint
          echo "$RUNNER_TEMP" >> "$GITHUB_PATH"
          pipx install zizmor==<version>
      - run: bun run ci:workflows     # actionlint && zizmor --min-severity medium .github
```

## agent-review.yml skeleton

```yaml
name: agent-review
on:
  pull_request:
    types: [labeled]
permissions:
  contents: read
concurrency:
  group: agent-review-${{ github.event.pull_request.number }}-${{ github.event.label.name }}   # label in the group (CI-37)
  cancel-in-progress: true
jobs:
  review:
    # exclude a label that starts another paid workflow, so one label never pays twice (CI-36)
    if: startsWith(github.event.label.name, 'review:') && github.event.pull_request.head.repo.full_name == github.repository
    runs-on: ubuntu-latest
    timeout-minutes: 30
    permissions: { contents: read, pull-requests: write, issues: write, id-token: write }
    env:
      LABEL: ${{ github.event.label.name }}
      PR: ${{ github.event.pull_request.number }}
      BASE: ${{ github.base_ref }}
      REPOSITORY: ${{ github.repository }}
    steps:
      - uses: actions/checkout@<sha> # v7.0.1
        with: { fetch-depth: 0, persist-credentials: false }
      - uses: ./.github/actions/setup
      - id: route
        run: bun run ci:review --label "$LABEL" --pr "$PR" --repository "$REPOSITORY" --base "origin/$BASE" --github-output
      - if: steps.route.outputs.run == 'false' && !env.ACT                              # CI-32
        env: { GH_TOKEN: "${{ github.token }}", REASON: "${{ steps.route.outputs.reason }}" }
        run: gh pr comment "$PR" --repo "$REPOSITORY" --body "$REASON"
      - if: steps.route.outputs.run == 'true' && !env.ACT                               # CI-34
        env: { TOKEN: "${{ secrets.CLAUDE_CODE_OAUTH_TOKEN }}" }
        run: '[ -n "$TOKEN" ] || { echo "::error::Add the CLAUDE_CODE_OAUTH_TOKEN secret (claude setup-token)."; exit 1; }'
      - if: steps.route.outputs.run == 'true' && !env.ACT
        uses: anthropics/claude-code-action@<sha> # v1.x
        with:
          claude_code_oauth_token: ${{ secrets.CLAUDE_CODE_OAUTH_TOKEN }}
          prompt: ${{ steps.route.outputs.prompt }}
          claude_args: >-
            --model ${{ steps.route.outputs.model }}
            --max-turns ${{ steps.route.outputs.max_turns }}
            --allowedTools "mcp__github_inline_comment__create_inline_comment,Read,Grep,Glob,Bash(gh pr comment:*),Bash(gh pr diff:*),Bash(gh pr view:*)"
      - if: always() && !env.ACT                                                         # CI-30
        env: { GH_TOKEN: "${{ github.token }}" }
        run: gh pr edit "$PR" --repo "$REPOSITORY" --remove-label "$LABEL"
```

## reviews.json

```json
{
  "labels": {
    "review:code": { "prompt": "code.md", "model": "<mid-tier model id>", "maxTurns": 30 },
    "review:backend": { "prompt": "backend.md", "model": "<mid-tier model id>", "maxTurns": 30, "paths": ["apps/api/**", "packages/core/**"] },
    "review:frontend": { "prompt": "frontend.md", "model": "<mid-tier model id>", "maxTurns": 30, "paths": ["apps/web/**", "packages/ui/**"] },
    "review:tests": { "prompt": "tests.md", "model": "<mid-tier model id>", "maxTurns": 30, "paths": ["**/test/**", "**/*.test.ts"] },
    "review:deep": { "prompt": "deep.md", "model": "<top-tier model id>", "maxTurns": 80 }
  }
}
```

Labels must match `review:<lowercase>`, so a label that means something else (`bug`, `e2e`) never starts an agent.
`ci:review-labels` creates them from this file with `gh label create --force`.

## A paid audit moved to on demand (when the person decides, CI-36)

- Trigger: `pull_request: types: [labeled]` plus `workflow_dispatch` with the pull request number.
- Job `if:` on the label name, fork guard kept.
- `concurrency` moved from the workflow to the job (CI-37).
- Last step removes the label (`if: always() && github.event_name == 'pull_request' && !env.ACT`).
- The generic agent-review job excludes that label.
