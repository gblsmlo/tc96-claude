import { describe, expect, it } from 'bun:test'
import { existsSync } from 'node:fs'
import path from 'node:path'
import { isScope, readScopes, resolveScope } from './test-scope'

const root = path.resolve(import.meta.dir, '..')
const scopes = readScopes()

describe('scopes.json', () => {
  for (const name of Object.keys(scopes)) {
    it(`${name} points at existing paths`, () => {
      const scope = resolveScope(scopes, name)
      for (const dir of [...scope.bun, ...scope.biome])
        expect(existsSync(path.join(root, dir))).toBe(true)
      for (const dir of scope.stories)
        expect(existsSync(path.join(root, 'apps/storybook', dir))).toBe(true)
      for (const dep of scope.dependents)
        expect(isScope(scopes, dep)).toBe(true)
    })
  }

  it('derives a folder the map does not list', () => {
    expect(resolveScope(scopes, 'stats').stories).toEqual(['src/patterns/stats/'])
  })

  it('rejects a folder that is not a pattern', () => {
    expect(isScope(scopes, 'nope')).toBe(false)
  })
})
