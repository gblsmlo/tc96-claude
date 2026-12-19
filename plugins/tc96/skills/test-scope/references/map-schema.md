---
description: The schema of the scope map, what does not belong in it, and its test.
---

# Map schema

`scripts/scopes.json` holds one entry per scope that needs more than derivation (`TEST-SCOPE-01`). Every field is optional; a field present overrides the derived one.

| Field | Type | Use it for |
| --- | --- | --- |
| `dependents` | `string[]` | direct scopes whose stories mount this one at runtime; `--deps` adds their story filters and follows their own dependents (`TEST-SCOPE-14`). A name may be a block (`blocks/data/crm/crm-3`) or a sub-folder |
| `watch.story` | path from the repo root | the story file the watch scenario rewrites |
| `watch.source` | path from the repo root | a source file outside the Vitest root, to prove `TEST-SCOPE-07` |
| `watch.lib` | path from the repo root | a pure file covered by `bun test`, to time the bun rerun |
| `bun`, `stories`, `biome` | `string[]` | **only** when the folder cannot be derived; say why in the PR |

## What does not belong in the map

- A path the runner derives from the folder name.
- A dependent inferred from a name ("data-grid sounds related"). Confirm an import of the scope in the dependent's source first.
- A dependent that only imports a type (`import type`): `typecheck` covers it (`TEST-SCOPE-14`).
- A transitive dependent: declare `editable → properties` and `properties → checklist`, not `editable → checklist`.
- Watch files on a scope too large for the edit loop: put them on its sub-scope (`"properties/display/date": { "watch": … }`, `TEST-SCOPE-13`).
- A story filter without a trailing `/` (`TEST-SCOPE-02`).

## Map test (`TEST-SCOPE-09`)

```ts
for (const name of Object.keys(scopes)) {
  it(`${name} points at existing paths`, () => {
    const scope = resolveScope(scopes, name)
    for (const dir of [...scope.bun, ...scope.biome]) expect(existsSync(join(root, dir))).toBe(true)
    for (const dir of scope.stories) expect(existsSync(join(root, '<vitest root>', dir))).toBe(true)
    for (const file of Object.values(scope.watch ?? {})) expect(existsSync(join(root, file))).toBe(true)
    for (const dep of scope.dependents) expect(isScope(scopes, dep)).toBe(true)
  })
}
it('derives a folder the map does not list', () => { /* expected bun, stories, biome */ })
it('rejects a folder that is not a scope', () => { expect(isScope(scopes, 'nope')).toBe(false) })
```

Run it with the repository's script tests (`bun test scripts`), so a moved folder fails before anyone runs a scope.
