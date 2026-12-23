---
title: moon
kind: guide
version: 0.1.0
description: "What moon is, what it owns in a Bun monorepo (which tasks run, in which order, and what comes from the cache) and what stays outside it (the command text, lint, format, store builds), which version this guide targets, how it is set up with Bun workspaces that ship source, how native apps fit in, and the MOON-* rules on inputs, the cache and versions. Read before adding moon to a monorepo, writing a moon.yml, or trusting a cached task."
origin: tc96-claude
local-changes: []
defines: [MOON]
rules: [TOOL, TEST, CI, BUN-PKG]
aliases:
  - moonrepo
  - task runner
  - task cache
  - affected
docs: https://moonrepo.dev/docs
mcp: none
---

# moon

## Contents

1. Definition
2. Responsibility
3. Version line
4. Setup
5. Native apps in the graph
6. Commands
7. Where to look up the API
8. Rules (`MOON-*`)
9. Sources

## 1. Definition

moon is a task runner for monorepos, written in Rust. It reads the projects of
a workspace, builds a graph of their tasks, runs the tasks a change affects and
restores the others from a cache keyed by the hash of each task's inputs.

## 2. Responsibility

What moon owns in a monorepo:

- Which tasks run for a change, and in which order.
- What comes from the cache.
- The list of files each task reads (`inputs`) and writes (`outputs`).

What moon does not own:

| Concern | Owner |
|---|---|
| The command of a task | the `scripts` of the workspace's `package.json`, run by Bun |
| Installing dependencies | `bun install` ([bun.md](../typescript/bun.md)) |
| Lint, format, boundaries between packages | [Tooling](../../foundations/tooling.md), [lint-enforcement.md](../lint-enforcement.md) |
| Installers and store builds | a workflow of their own: [tauri.md](../rust/tauri.md), [expo.md](../typescript/expo.md) |

## 3. Version line

Written for moon 3.0.0-alpha.2 with Bun 1.5.0, the pair validated in tc96-mono.
2.6.10 is the stable line; a project takes the alpha only by a decision record.

Measured in tc96-mono, on 2.6.10: the push hook with every test selected took
173 s with the former planner, 105 s with moon and an empty cache, and 0.75 s
with a full one.

## 4. Setup

`.moon/workspace.yml` mirrors the `workspaces` of the root `package.json`:

```yaml
versionConstraint: '=3.0.0-alpha.2'
telemetry: false
projects:
  globFormat: source-path
  globs:
    - 'apps/*/package.json'
    - 'packages/core/*/package.json'
pipeline:
  installDependencies: false
  syncProjects: false
  syncWorkspace: false
```

`source-path` makes the folder the project's id (`apps/api`). The default takes
the folder's name, which collides between `apps/api` and `packages/auth/api`.

`.moon/toolchains.yml` names both toolchains, since moon reads a `package.json`
project as Node by default:

```yaml
javascript:
  packageManager: bun
  inferTasksFromScripts: false
  syncPackageManagerField: false
  syncProjectWorkspaceDependencies: false
bun:
  version: '1.5.0'
```

`.moon/tasks/bun.yml` gives `test` and `typecheck` to every project that has a
`tsconfig.json`:

```yaml
inheritedBy:
  file: 'tsconfig.json'
tasks:
  test:
    command: 'bun run test'
    deps:
      - target: 'sources'
        cacheStrategy: hash
  typecheck:
    command: 'bun run typecheck'
    deps:
      - target: 'sources'
        cacheStrategy: hash
```

`sources` is the task that carries `MOON-02`, in `.moon/tasks/all.yml`:

```yaml
implicitInputs:
  - '/*'
  - '/.github/**/*'
  - '/.moon/*.yml'
  - '/.moon/tasks/**/*'
tasks:
  sources:
    command: 'true'
    deps:
      - target: '^:sources'
        cacheStrategy: hash
    options:
      internal: true
```

`.gitignore` takes `.moon/cache` and `.moon/docker`.

CI restores `.moon/cache/blobs`, `manifests` and `objects`, runs `moon setup`,
then `moon ci` on a pull request and `moon run` on the default branch.

## 5. Native apps in the graph

`apps/mobile` and `apps/desktop` enter by the `apps/*` glob and inherit `test`
and `typecheck` like any app.

- The desktop adds its Rust checks as tasks in its `moon.yml` that call the
  `package.json` scripts, with `src-tauri/**/*` in `inputs`.
- The Rust toolchain of moon stays off: one crate gains nothing from it, and
  Cargo already caches its own builds.
- moon's Rust handbook answers "No, definitely not!" to caching `target/`, so
  the Rust tasks declare no `outputs`.
- A file that git ignores stays out of a task's hash. Seen in tc96-mono: with
  `/apps/**/*` as an input, a new file under the ignored `src-tauri/target`
  kept the task cached, and a new file git does not ignore ran it again.

## 6. Commands

| Runs | Command |
|---|---|
| one task of one project | `bunx moon run apps/api:test` |
| a task in every project | `bunx moon run :typecheck` |
| what a branch affects | `bunx moon run :test --affected --base origin/main --affected-depth deep` |
| the same as CI | `bunx moon ci :test :typecheck --base origin/main --affected-depth deep` |
| without the cache | add `--cache off` |
| stop the background process | `bunx moon daemon stop` |

moon 3 leaves a daemon running after a command.

## 7. Where to look up the API

- [moonrepo.dev/docs](https://moonrepo.dev/docs): project, tasks, workspace and
  toolchain configuration; the Bun and Rust handbooks; CI.
- The JSON schemas moon writes to `.moon/cache/schemas`, which match the
  installed version.
- moon has no MCP server configured in this plugin (`mcp: none`).

## 8. Rules (`MOON-*`)

No skill applies moon, so its rules stay here (`KNOW-14`).

- **`MOON-01`** A task that reads a file outside its project declares that path
  in `inputs`. An undeclared path is silent: the task comes from the cache and
  the gate is green without running. A test of the repository checks it for
  tests that resolve the root.
- **`MOON-02`** In a monorepo whose packages ship source, the hash of a task
  covers its transitive dependencies, through the `sources` task of § 4. An
  input of `project: '^'` reaches only the direct ones.
- **`MOON-03`** The command of a task is a `package.json` script; `moon.yml`
  only calls it. The person and moon run the same text (`TOOL-02`).
- **`MOON-04`** The versions of moon and Bun are exact, and the Bun version of
  `toolchains.yml` equals `packageManager`. CI runs `moon setup`: without it,
  moon runs whatever Bun is on the `PATH`.
- **`MOON-05`** A nightly job runs the same tasks with the cache and without it,
  and fails when only the cached run passes. It is the check that finds what
  `MOON-01` missed.
- **`MOON-06`** A task that reads the environment, a database or the network is
  not cached.
- **`MOON-07`** Generated native folders (`target`, `gen`, `ios`, `android`) are
  in `.gitignore` before a task reads `/apps/**/*`.
- **`MOON-08`** A new folder at the root enters `implicitInputs` in the same
  change; outside it, a change there affects no task.

## 9. Sources

- tc96-mono, pull requests #206, #207, #209, #210 and #211, and the
  configuration of the branch `chore/moon`: every setting of § 4, the measures
  of § 3, the false-green cases behind § 8. The ignored-file case of § 5 was run
  on moon 3.0.0-alpha.2 on 2026-12-23.
- [Bun handbook](https://moonrepo.dev/docs/guides/javascript/bun-handbook): the
  `javascript` toolchain beside `bun`; Node as the default.
- [Rust handbook](https://moonrepo.dev/docs/guides/rust/handbook): Cargo
  workspaces, `target/` out of the cache.
- [Releases](https://github.com/moonrepo/moon/releases): 2.6.10 as the latest
  stable and 3.0.0-alpha.2 as a pre-release, read on 2026-12-23.
