---
name: npm-release
description: Release @tc96/ui and @tc96/cli to npm together, under one version, only in the gblsmlo/tc96-ui repository. Takes the next version from the changesets, prepares the chore/release-X.Y.Z branch and PR, runs the release gate, and after the owner merges the PR follows the Publish workflow, which publishes both packages to npm and creates the GitHub release on its own, then confirms the version on npm. Use when asked to release, publish, cut or ship a new version of the package or the CLI, bump its version, or check whether a publish finished. Do not use for publishing another package, for npm login or token setup, or to change the release workflows themselves.
---

# npm release of @tc96/ui and @tc96/cli

The two packages share one version and are released together (ADR 0034). They are never published from a laptop. Merging a PR that changes the version in `packages/ui/package.json` into `main` runs `.github/workflows/publish.yml`, which publishes `dist/ui` and then `dist/cli` to npm with provenance through the trusted publisher and then creates the GitHub release `vX.Y.Z`. The owner's only step is merging the release PR. No `npm login` is needed in CI.

## Facts this flow depends on

| What | Where |
| --- | --- |
| The version of both packages | `packages/ui/package.json`; `packages/registry/src/build-registry.ts` reads it for `@tc96/cli` |
| What decides the next version | the files in `.changeset/`, applied by `bun run ui:version`, which also writes `packages/ui/CHANGELOG.md` |
| Local release gate | `bun run release:check` (full `check`, consumer registry, SSR and package tests, view benchmarks, `pack:check`, `ui:pack:check`) |
| CI release gate | `.github/workflows/tooling.yml` (jobs `static` and `package` on every PR, job `release` with the consumer tests, benchmarks and `pack:check`), `.github/workflows/unit.yml` (one job per `test:*` suite) and `.github/workflows/storybook.yml` (play tests in shards, `storybook:build`, `docs:build` and the `storybook` gate job), the release jobs on PRs whose branch starts with `chore/release-`; the `skip-storybook` label skips only the play shards |
| Publish | `.github/workflows/publish.yml`: on a push to `main` that touches `packages/ui/package.json`, or `workflow_dispatch`; builds both, stops when the tag `vX.Y.Z` exists, runs typecheck, test, `public-api:check`, `test:consumer:package`, `pack:check` and `ui:pack:check`, publishes each package npm does not have yet, `@tc96/ui` first, and creates the GitHub release |

Verify these against the files before step 1; if one moved, follow the file and say so.

## Rules

- Each step that changes something shared waits for the owner's go-ahead: pushing the release branch and, above all, merging the PR, which publishes to npm and cannot be undone.
- Never run `npm publish`, `npm unpublish` or `npm deprecate` yourself.
- Commit messages and PR bodies follow the repository rules: no attribution trailer.

## Step 1: Check what goes in

1. Make sure every PR meant for this release is merged into `main`.
2. Run `bunx changeset status --verbose`. It prints the next version and the changesets behind it.
3. Compare them with the commits since the last tag, `git log --no-merges --format=%s vA.B.C..origin/main`. A change that reaches a consumer (package, block, theme or CLI) and has no changeset gets one for `@tc96/ui` in the release PR: `minor` for a feature or a breaking change, `patch` for a fix.
4. Show the owner the version and the list. A breaking change stays a minor while the version is below 1.0; going to `1.0.0` is the owner's call, never inferred, so a `major` changeset stops the release until the owner answers.

## Step 2: Prepare the release branch

```bash
git switch main && git pull --ff-only
git switch -c chore/release-X.Y.Z
bun run ui:version
bun install
```

`bun install` writes the new version to `bun.lock`. The diff holds only the deleted changesets, `packages/ui/CHANGELOG.md`, `packages/ui/package.json` and `bun.lock`. Commit:

```
chore(release): prepare X.Y.Z
```

The `chore/release-` prefix matters: it is what makes the `release` job of `Tooling` and the `Storybook` workflow run on the PR.

## Step 3: Test

1. Run `bun run release:check` locally. The story tests alone take about 15 minutes; run it in the background and read the log when it ends.
2. If a step fails, quote the failing lines. A failure caused by the release itself (version, pack) is fixed on this branch. A failure that already exists on `main` is not fixed here: link or file its issue and let the owner decide whether to release anyway, because `publish.yml` runs no story test.
3. After the owner's go-ahead, push and open the PR (title `chore(release): prepare X.Y.Z`, `Closes: none`), then wait for the checks with `gh pr checks <number> --watch`.

## Step 4: Wait and confirm

After the owner merges the PR:

1. Find the run the merge started and follow it:

   ```bash
   gh run list --workflow publish.yml --branch main --limit 1 --json databaseId,status,conclusion,headSha
   gh run watch <databaseId> --exit-status
   ```

   `headSha` is the merge commit. If no run shows up within a minute, check that the merge touched `packages/ui/package.json`; otherwise start it with `gh workflow run publish.yml --ref main` after the owner agrees.
2. Confirm npm serves both and the release exists; the registry can lag a minute behind:

   ```bash
   npm view @tc96/ui dist-tags
   npm view @tc96/cli dist-tags
   gh release view vX.Y.Z --json url
   ```

   `latest` must be `X.Y.Z` in both. Where `npm` commands are blocked, ask the owner to run them.
3. Report: version, release URL, publish run URL and conclusion, and the `npm view` output.

## When the publish fails

- Read the failing step with `gh run view <databaseId> --log-failed` and quote it.
- A transient failure (network, npm 5xx) is retried with `gh run rerun <databaseId> --failed` after the owner agrees.
- `E404` on the npm `PUT` means the trusted publisher of that package on npmjs.com does not match `gblsmlo/tc96-ui` and `publish.yml`. Each package has its own.
- A failure after one or both packages were published is fixed by rerunning the job: it publishes only what npm lacks and creates the release last.
- A failure in the code means `main` cannot publish: fix on `main` and release the next patch.

## Output

```
Release: X.Y.Z (minor|patch, from <last tag>)
Gate: release:check <passed|failed at step>, PR #N checks <state>
Release: <release URL>
Publish run: <run URL> <conclusion>
npm: <npm view output of both packages>
Open items: <one line each, or none>
```
