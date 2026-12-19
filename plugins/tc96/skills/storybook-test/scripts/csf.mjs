import { readFileSync, readdirSync, statSync } from 'node:fs'
import { createRequire } from 'node:module'
import path from 'node:path'
import { pathToFileURL } from 'node:url'

export class InputError extends Error {}

export async function loadCsfTools(cwd = process.cwd()) {
  const require = createRequire(path.join(cwd, 'package.json'))
  let resolved
  try {
    resolved = require.resolve('storybook/internal/csf-tools')
  } catch {
    throw new InputError(
      `storybook/internal/csf-tools is not resolvable from ${cwd}: run from the workspace where Storybook is installed`
    )
  }
  return import(pathToFileURL(resolved).href)
}

export function storyFiles(targets) {
  const files = []
  for (const target of targets) {
    const stat = statSync(target, { throwIfNoEntry: false })
    if (!stat) throw new InputError(`not found: ${target}`)
    if (stat.isFile()) files.push(path.resolve(target))
    else collect(path.resolve(target), files)
  }
  return files
}

function collect(dir, files) {
  for (const entry of readdirSync(dir, { withFileTypes: true })) {
    if (entry.name === 'node_modules') continue
    const full = path.join(dir, entry.name)
    if (entry.isDirectory()) collect(full, files)
    else if (/\.stories\.(t|j)sx?$/.test(entry.name)) files.push(full)
  }
}

export const untitledPrefix = 'untitled-file'

export function parseStoryFile(csfTools, file, code = readFileSync(file, 'utf8')) {
  let untitled = false
  const makeTitle = (title) => {
    if (title) return title
    untitled = true
    return untitledPrefix
  }
  const csf = csfTools.loadCsf(code, { fileName: file, makeTitle }).parse()
  return { csf, code, untitled }
}

export function effectiveTags(base, metaTags = [], storyTags = []) {
  const tags = new Set(base)
  for (const tag of [...metaTags, ...storyTags]) {
    if (tag.startsWith('!')) tags.delete(tag.slice(1))
    else tags.add(tag)
  }
  return [...tags]
}
