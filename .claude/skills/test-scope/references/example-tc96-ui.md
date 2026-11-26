# Example — tc96-ui

How the declared map was chosen and built in `gblsmlo/tc96-ui` (PR #575, 2026-11-26), a Bun monorepo with patterns in `packages/ui/src/patterns/<folder>`, stories in `apps/storybook/src/patterns/<folder>/` and two Vitest browser projects (`storybook`, `storybook-dark`).

## 1. Three approaches measured on one change

The change renamed a `CollectionFrame` prop. Each approach ran from the same commit:

| Approach | Result |
| --- | --- |
| declared scope `collection` | 62 s, 10 files, 50/50 |
| `vitest --changed main` | 485 s to select 465 of 1366 story files; not run (over a 120-file budget) |
| watch | story rerun 14 s; `packages/ui` edit never reran |

Why the graph lost: `grep -rl "from '@tc96/ui/patterns'" apps/storybook/src | wc -l` gave 371. Every story importing the barrel depends on every pattern (`TEST-SCOPE-05`). The first selection also included unrelated folders because the diff held a modified `package.json` (`TEST-SCOPE-06`).

## 2. The trailing-slash bug

The first declared run reported 20 files and one failure in `collection-toolbar/usages.stories.tsx`, a folder outside the scope. Vitest had matched `src/patterns/collection` as a substring. With `src/patterns/collection/` the run became 10 files, 50/50 (`TEST-SCOPE-02`). The failing story was a pre-existing failure, reported in the PR and not fixed there.

## 3. The watch that never reran

| Attempt | Finding |
| --- | --- |
| `vitest --watch` | exited at once: `ENOSPC: System limit for number of file watchers reached`; the runner waited 900 s on a dead process until fail-fast was added (`TEST-SCOPE-08`) |
| count per process | Cursor held 119,827 of 120,316 watches, including a worktree's `node_modules` |
| `CHOKIDAR_USEPOLLING=1` | Vitest started; story edits reran, `packages/ui` edits did not |
| `files.watcherExclude` in Cursor | watches released without restart; `bun test --watch` rerun in 0.9 s; `packages/ui` still silent |
| watcher plugin + `forceRerunTriggers` | `packages/ui` edit reran the scope in 41.5 s (`TEST-SCOPE-07`) |

## 4. Refactors and their indicators

| Change | Before | After |
| --- | --- | --- |
| trailing slash on filters | 20 files, 93/94 | 10 files, 50/50 (intended, explained) |
| watcher plugin in `vitest.config.ts` | 10 files, 50/50, 62.1 s | 10 files, 50/50, 65.1 s at load 10 (noise) |
| derived scopes, map reduced to dependents and watch files | 10 files, 50/50 | 10 files, 50/50, 60.8 s; `stats` derived: 6 files, 41/41, bun test skipped |
| removal of the `changed` scenario | `stats` 41/41 | `stats` 41/41 |

## 5. The resulting flow

```bash
bun run test:scope collection --scenario=watch   # while editing
bun run test:scope collection                    # closing a step, ≈1 min
bun run test:scope collection --deps             # touching what the layouts mount, ≈4 min
```

CI keeps `bun run check` with both themes and every story (`TEST-SCOPE-11`).
