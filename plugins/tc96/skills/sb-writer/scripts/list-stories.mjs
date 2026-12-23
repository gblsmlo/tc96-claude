#!/usr/bin/env node
import { existsSync } from 'node:fs'
import path from 'node:path'
import { InputError, effectiveTags, loadCsfTools, parseStoryFile, storyFiles } from './csf.mjs'

const usage = `Usage: node list-stories.mjs [--preview-tags a,b] [--json] <file or folder>...

Run from the workspace where Storybook is installed. Prints one row per story:
id, test name (the title Vitest and -t use), effective tags, file.
--preview-tags: the tags the preview adds (read them in .storybook/preview.*).
Default tags of every story: dev, test, manifest.`

const args = process.argv.slice(2)
if (args.length === 0 || args.includes('--help')) {
  console.log(usage)
  process.exit(args.length === 0 ? 4 : 0)
}

let previewTags = []
let json = false
const targets = []
for (let index = 0; index < args.length; index += 1) {
  const arg = args[index]
  if (arg === '--json') json = true
  else if (arg === '--preview-tags') previewTags = (args[++index] ?? '').split(',').filter(Boolean)
  else targets.push(arg)
}
if (previewTags.some((tag) => existsSync(tag))) {
  console.error(`--preview-tags takes tag names; "${previewTags.join(',')}" is a path. Omit the flag when the preview sets no tags.`)
  process.exit(4)
}
if (targets.length === 0) {
  console.error('no file or folder given')
  process.exit(4)
}

try {
  const csfTools = await loadCsfTools()
  const base = effectiveTags(['dev', 'test', 'manifest'], previewTags)
  const rows = []
  const problems = []
  for (const file of storyFiles(targets)) {
    const relative = path.relative(process.cwd(), file)
    let parsed
    try {
      parsed = parseStoryFile(csfTools, file)
    } catch (error) {
      problems.push(`${relative}: does not parse: ${error.message.split('\n')[0]}`)
      continue
    }
    const { csf, untitled } = parsed
    const idUnknown = untitled && !csf.meta.id
    if (idUnknown) {
      problems.push(
        `${relative}: no title, so Storybook derives it from the stories glob; read this file's ids with: storybook tools docs list --withStoryIds`
      )
    }
    for (const story of Object.values(csf._stories)) {
      rows.push({
        id: idUnknown ? `(no title)--${story.id.split('--')[1]}` : story.id,
        name: story.name,
        tags: effectiveTags(base, csf.meta.tags, story.tags),
        file: relative
      })
    }
  }
  if (json) {
    console.log(JSON.stringify({ stories: rows, problems }, null, 2))
  } else {
    for (const row of rows) console.log([row.id, row.name, row.tags.join(','), row.file].join('\t'))
    const tested = rows.filter((row) => row.tags.includes('test')).length
    const hidden = rows.filter((row) => !row.tags.includes('dev'))
    console.log(`\n${rows.length} stories, ${tested} with the test tag, ${hidden.length} without dev`)
    for (const row of hidden) console.log(`not in the sidebar: ${row.id}`)
    for (const problem of problems) console.log(`problem: ${problem}`)
  }
  process.exit(problems.length > 0 ? 1 : 0)
} catch (error) {
  console.error(error instanceof InputError ? error.message : error)
  process.exit(4)
}
