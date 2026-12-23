---
title: Proposal — moon as the task runner of tc96-mono and of the harness monorepo setup
kind: review
description: "Trade-offs of adding moonrepo/moon to tc96-mono and to the monorepo setup of the tc96 harness: what moon adds (task cache, remote cache, task inheritance), what it duplicates or does worse than what exists (affected scope of the tc96-ci-kit planner and bun-verify.sh, import-level boundaries of oxlint and package-checks), what it costs each layer of the harness, and the measured spike that decides it. Read before adding a task runner or a build cache to a tc96 monorepo, the monorepo template, bun-verify.sh or tc96-ci-kit."
status: superseded in part by 2026-12-23-native-apps.md
rules: [KNOW, WRITE, TOOL, TEST, TEST-SCOPE]
---

# Proposal: moon as the task runner of tc96-mono and of the harness

## Contents

1. Goal
2. What exists today
3. What moon offers, against what exists
4. Costs in tc96-mono
5. Costs in the harness monorepo setup
6. Recommendation
7. The spike
8. Decisions
9. Acceptance criteria (the judge's checklist)
10. Sources

> On 2026-12-23 the owner decided that moon is responsible for the tasks of
> tc96-mono and enters the monorepo setup. Decisions 1 and 5 of § 8 no longer
> hold; the costs of §§ 4 and 5 still do. The order of the work is in the
> [native apps roadmap](2026-12-23-native-apps.md).

## 1. Goal

Decide whether [moon](https://moonrepo.dev) becomes the task runner of
tc96-mono and, after it, of the monorepo setup the harness gives a new
project (`templates/monorepo/`, `bin/new-project.sh`, `bun-verify.sh`,
tc96-ci-kit).

The answer of this proposal: **not as a base, not now.** First a measured
spike in tc96-mono with the task cache only (§ 7). moon adds a task cache, a
remote cache and task inheritance, which nothing in the harness does today;
it does the affected scope and the package boundaries worse than what already
exists. moon pays for itself only if the cache alone outweighs one more tool.

## 2. What exists today

Read on 2026-12-21.

| Concern | tc96-mono and the harness |
| --- | --- |
| Running tasks across packages | `bun run --filter` and `--parallel` in the root `package.json` |
| Task cache | none; `bun run check` runs from scratch every time (about 50 s) |
| Affected scope, CI | tc96-ci-kit planner (`.github/ci/plan.json`): unit groups, shards by committed timings, labels, `documents`, `merge_group` |
| Affected scope, git hooks | `tc96-affected` (`ci:affected` at pre-push, from the ci-kit lefthook) |
| Affected scope, agent | `plugins/tc96/hooks/bun-verify.sh`: changed packages and their declared `workspace:` dependents (`TOOL-12`, `TEST-08`) |
| Package boundaries | the `tc96` manifest of each workspace (its kind), oxlint rules per kind folder, knip and `package-checks`, at the **import** level |
| Toolchain pinning | `packageManager: bun@1.4.5` and `bun.lock` (`TOOL-05`) |
| Scaffolding | `template:init` in tc96-mono; `new-project.sh` in the harness |

`TEST-SCOPE` § 3 lists "Turborepo or Nx task graphs as the scope source" as
not verified.

## 3. What moon offers, against what exists

| Concern | What moon offers | Net |
| --- | --- | --- |
| Running tasks | a task graph, `deps`, persistent tasks (dev servers) | small gain: Bun already covers it |
| **Task cache** | a local cache keyed by the hash of each task's declared inputs | **the real gain** |
| Shared cache | any server of the Bazel remote cache API (Depot, bazel-remote); moonbase, moon's own service, was sunset; the setting is still `unstable_remote` | gain, still unstable |
| Affected scope | `moon ci` and `--affected`, over declared dependencies | **overlap**: the planner does more (groups, timed shards, labels, `documents`, merge queue) |
| Boundaries | project `layer` and `tags` with constraints, checked on declared dependencies only | **weaker** than the import-level check, and a second source of the kind already in the `tc96` manifest (`KNOW-01`) |
| Toolchain pinning | proto and moon toolchains | nothing new: `TOOL-05` already holds |
| Scaffolding | `moon generate` | partial overlap, not asked for |
| Repeated scripts | task inheritance from `.moon/tasks` | maintenance gain: each package stops repeating `typecheck` and `test` |

moon's `--affected` follows the package graph, the same graph the planner
uses. It does not fix the barrel case of `TEST-SCOPE` § 2, where a graph
selection degenerates into the whole suite.

## 4. Costs in tc96-mono

- **One more tool outside Bun.** A Rust binary with its own YAML
  (`.moon/workspace.yml`, `.moon/toolchains.yml`, a `moon.yml` per project).
  It goes against the question "does the runtime ship it? one dependency
  less" of the Tooling foundation, § 3.
- **A wrong cache passes the gate.** An input left undeclared turns into a
  cache hit, and the gate goes green without running. Each task's inputs need
  declaring and reviewing; tasks that read the environment or a database
  (`db:*`, the browser suite) stay uncached.
- **moon v2 is young.** v2.0 shipped in May 2026; v2.5 already broke the WASM
  plugin API. Since v2, Bun needs the `javascript` toolchain declared too. The
  team is small, and the moonbase sunset shows that risk.
- **`TOOL-02` needs a choice.** Either the `package.json` scripts wrap
  `moon run`, or moon calls the scripts. The ci-kit lefthook calls
  `ci:staged`, `ci:static` and `ci:affected`; every caller keeps calling the
  same command.

## 5. Costs in the harness monorepo setup

Making moon the default touches almost every layer:

1. **`bun-verify.sh`**, the stop hook: two paths, with and without moon, or a
   delegation to `moon run --affected :typecheck :test`. Its own workspace
   graph stays for projects without moon.
2. **tc96-ci-kit**: the planner gains a moon mode or is replaced. The pending
   [CI proposal](2026-12-21-ci-github.md) grows the planner (K1 to K3:
   `build_matrix`, `bdd_matrix`) and its Build pillar ("build once, artifacts
   by commit") overlaps moon's cache. **This decision comes before that work
   starts**, or the work is done twice.
3. **Docs**: a guide `plugins/tc96/docs/stack/moon/`, a decision record, and
   changes to `TOOL-*` and `TEST-SCOPE`.
4. **Templates**: `templates/monorepo/`, `tests/consumers/monorepo/`,
   `new-project.sh` and `bin/validate.sh`.
5. **Agents**: models know moon far less than Turborepo or Nx, so every
   setting needs a guide behind it.

## 6. Recommendation

1. The harness does not change now: no moon in the template, in
   `bun-verify.sh` or in tc96-ci-kit.
2. A spike on a branch of tc96-mono (§ 7) decides it, against criteria fixed
   before it starts.
3. If the spike passes: a decision record in tc96-mono, then
   `stack/moon/` in the plugin, and moon enters the harness monorepo setup as
   an option (`new-project.sh --monorepo --moon`), not as the default.
4. If the spike fails: the planner stays alone, and the Build pillar of the
   CI proposal covers "build once" with artifacts.
5. If the spike shows that only the cache matters, Turborepo is measured the
   same way before the choice: it supports Bun, has a hosted or self-hosted
   remote cache, a smaller config, and agents know it better.

## 7. The spike

On a branch of tc96-mono, moon v2 with the `javascript` and `bun`
toolchains:

- `typecheck`, `test` and `build` cached, inferred from the scripts;
- `.moon/cache` kept in the GitHub Actions cache, with no remote cache server;
- boundaries stay in oxlint, knip and `package-checks`; the planner stays in
  charge of the affected scope;
- every number measured with `baseline/baseline.py` of tc96-ci-kit, before
  and after.

| Indicator | How | Proposed threshold |
| --- | --- | --- |
| `check`, cold | fresh clone, empty cache | not slower than today (about 50 s) |
| `check`, warm | second run, no change | under 15 s |
| Cache hit rate in CI | moon's run report over 30 days of pull requests | reported, no threshold |
| CI p50 and p90 minutes | `baseline.py summarize` | p50 at least 30% lower |
| Success rate of `main` | `baseline.py summarize` | not lower |
| False green | one planted failure in an input left out of a task | caught before the spike is accepted |

## 8. Decisions

| # | Decision | State |
| --- | --- | --- |
| 1 | moon in the harness now | Replaced on 2026-12-23: yes, after the validation in tc96-mono. |
| 2 | Spike in tc96-mono, cache only | Proposed: yes, before the CI proposal's K1 to K3 start. |
| 3 | Thresholds of § 7 | Open: the owner fixes them before the spike. |
| 4 | Remote cache server (Depot, bazel-remote) | Open: only after the spike, and only once `unstable_remote` is stable. |
| 5 | moon in the harness if the spike passes | Replaced on 2026-12-23: the option `--moon`, in step F of the [roadmap](2026-12-23-native-apps.md). |
| 6 | Turborepo measured the same way | Proposed: yes, if the spike shows that only the cache matters. |

## 9. Acceptance criteria (the judge's checklist)

- [ ] The spike's numbers sit in tc96-mono next to its CI baseline, before
      and after, measured with `baseline.py`.
- [ ] The planted false-green case of § 7 was caught.
- [ ] No boundary moved out of oxlint, knip or `package-checks`.
- [ ] `ci:staged`, `ci:static` and `ci:affected` still exist and the git
      hooks call them (`TOOL-02`).
- [ ] The decision is a decision record in tc96-mono; if moon is adopted,
      `stack/moon/` exists in the plugin and `bin/validate.sh` passes.
- [ ] Every external claim links its source; each tool version is a release.

## 10. Sources

- tc96-mono `package.json`, `lefthook.yml`, `packages/tooling/`, README;
  tc96-ci-kit README; `plugins/tc96/hooks/bun-verify.sh`; Tooling
  foundation; `TEST-SCOPE`; the CI proposal. Read on 2026-12-21.
- moon: [v2.0](https://moonrepo.dev/blog/moon-v2.0),
  [migration to 2.0](https://moonrepo.dev/docs/migrate/2.0),
  [Bun handbook](https://moonrepo.dev/docs/guides/javascript/bun-handbook),
  [remote cache](https://moonrepo.dev/docs/guides/remote-cache),
  [moonbase sunset](https://moonrepo.dev/blog/moonbase-sunset),
  [v2.5.0 release](https://newreleases.io/project/github/moonrepo/moon/release/v2.5.0).
- [InfoQ: moonrepo 2 release](https://www.infoq.com/news/2026/05/moonrepo-2-release/).
- [Depot: moonrepo cache](https://depot.dev/docs/cache/reference/moonrepo).
