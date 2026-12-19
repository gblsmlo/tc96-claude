---
description: The module layout of the scoped runner, its derivation, scenarios and output.
---

# Runner blueprint

The layout of a `test:scope` runner that satisfies doc § 3 and § 6. The reference implementation is `scripts/test-scope.ts` in `gblsmlo/tc96-ui`; adapt the roots and the repo checks to the target repository.

## Module surface

Export the pure parts so the map test can import them (`TEST-SCOPE-09`):

| Export | Does |
| --- | --- |
| `readScopes()` | reads the map JSON |
| `resolveScope(map, name)` | derives `{ bun, stories, biome, dependents }` from the folder and spreads the map entry over it; throws when the folder does not exist and the map has no entry |
| `isScope(map, name)` | `resolveScope` without the throw |
| `storyDirs(map, name, deps)` | the scope's story filters plus, with `deps`, the dependents' and theirs, breadth first with a `seen` set so a cycle stops (`TEST-SCOPE-14`); de-duplicated |
| `hasBunTests(dirs)` | whether any `*.test.{ts,tsx}` exists under the dirs |
| `parseBunTest(output)` | `Ran N tests across M files`, `N pass`, `N fail`, `N skip` |
| `parseVitestSummary(output)` | the `Test Files` and `Tests` lines of the default reporter, for watch mode |
| `table(results)` | the indicator table with one total row per scenario |

## Derivation

```ts
const folder = name.startsWith('blocks/') ? name : `patterns/${name}` // one prefix per layer the repo scopes
const source = `packages/ui/src/${folder}`                  // the repo's source root
const stories = `apps/storybook/src/${folder}`              // the repo's story root
return {
  bun: [source],
  stories: exists(stories) ? [`src/${folder}/`] : [],       // relative to the Vitest root, trailing slash (TEST-SCOPE-02)
  biome: exists(stories) ? [source, stories] : [source],
  dependents: [],
  ...mapEntry,
}
```

Nested folders derive with no extra code: `properties/display/date` resolves to `packages/ui/src/patterns/properties/display/date` and its story folder, which is how a large scope gets an edit-loop sub-scope (`TEST-SCOPE-13`).

## Steps of the declared scenario

```ts
[
  step('biome', ['bunx', 'biome', 'check', ...scope.biome]),
  hasBunTests(scope.bun) ? step('bun test', ['bun', 'test', '--isolate', ...scope.bun]) : skipped('bun test'),
  step('boundaries', [...repo check...]),
  step('overrides', [...repo check...]),
  stories.length ? vitestRun('plays', stories) : skipped('plays'),   // TEST-SCOPE-03
]
```

`vitestRun` passes `run --project=<light> --maxWorkers=2 --passWithNoTests --reporter=dot --reporter=json --outputFile.json=<tmp>` and reads the counts from the JSON (`numTotalTests`, `numPassedTests`, `numFailedTests`, `numPendingTests`, `testResults.length`).

Spawn every command with `FORCE_COLOR=0` and `NO_COLOR=1` so the parsers see plain text. Run the steps sequentially; never start a second Vitest process while one runs (`TEST-SCOPE-04`).

## Watch scenario

1. Spawn `vitest --watch --project=<light> --maxWorkers=2 <stories>` detached, with stdin ignored, buffering stdout and stderr.
2. Wait for `Waiting for file changes` or `Tests failed`. If the process exits first, return immediately with its last lines (`TEST-SCOPE-08`).
3. For each watch file (story, source), rewrite it with identical content, start the clock, wait for the next cycle end, record the counts.
4. Same for `bun test --watch` and the lib file, waiting for `Ran N tests across M files`.
5. Kill the process group (`process.kill(-pid)`) in a `finally`.
6. Skip the reruns when the initial run failed, so a dead watcher costs one timeout at most.

Offer `--poll` (`CHOKIDAR_USEPOLLING=1`) as a fallback when the inotify budget is gone; it does not make Vitest see sources outside its root (`TEST-SCOPE-07` still applies).

## Output

Print the table, write the raw results as JSON to `$TC96_TEST_SCOPE_DIR` or `$TMPDIR/<repo>-test-scope/<scope>-<timestamp>.json`, never inside the repository, and exit non-zero when any step failed.
