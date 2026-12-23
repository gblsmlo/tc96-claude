#!/usr/bin/env node
import { spawnSync } from 'node:child_process'
import { createHash } from 'node:crypto'
import { copyFileSync, existsSync, mkdirSync, readFileSync, rmSync, writeFileSync } from 'node:fs'
import os from 'node:os'
import path from 'node:path'
import { fileURLToPath } from 'node:url'
import { InputError, loadCsfTools, parseStoryFile } from './csf.mjs'

const usage = `Usage: node flip-plays.mjs --project <vitest project> [--runner "<prefix>"] [--no-baseline] [--dry-run] <file>#<Export>[@<n>] [...]
       node flip-plays.mjs --self-test

Run from the workspace where Storybook is installed. For each story it flips the
last expect(...) of its play, or the n-th in source order with @<n> (removes .not,
or adds it), runs the stories once in one Vitest project, restores every file and
checks the restore. One flip per story per run.

--runner       the command that starts Vitest (default: npx vitest run)
--no-baseline  skip the run before the flip (only right after a green run of the same files in the same project)
--dry-run      print the flips, change nothing, run nothing

Exit: 0 all proved · 1 a story not proved, not run, or failing before the flip ·
2 a play to flip by hand · 3 a restore does not match its copy · 4 input error`

const sha256 = (text) => createHash('sha256').update(text).digest('hex')

const skipKeys = new Set(['loc', 'leadingComments', 'trailingComments', 'innerComments', 'extra'])

function walk(node, visit, ancestors = []) {
  if (!node || typeof node.type !== 'string') return
  visit(node, ancestors)
  const inner = [...ancestors, node]
  for (const [key, value] of Object.entries(node)) {
    if (skipKeys.has(key)) continue
    if (Array.isArray(value)) for (const child of value) walk(child, visit, inner)
    else if (value && typeof value === 'object') walk(value, visit, inner)
  }
}

const isWaitForCall = (node) =>
  node.type === 'CallExpression' &&
  ((node.callee.type === 'Identifier' && node.callee.name === 'waitFor') ||
    (node.callee.type === 'MemberExpression' &&
      node.callee.property.type === 'Identifier' &&
      node.callee.property.name === 'waitFor'))

const isExpectCallee = (node) =>
  (node.type === 'Identifier' && node.name === 'expect') ||
  (node.type === 'MemberExpression' &&
    node.object.type === 'Identifier' &&
    node.object.name === 'expect' &&
    node.property.type === 'Identifier' &&
    node.property.name === 'soft')

function expectChain(call) {
  if (call.type !== 'CallExpression') return null
  const callee = call.callee
  if (callee.type !== 'MemberExpression' || callee.computed) return null
  let object = callee.object
  let notNode = null
  while (object.type === 'MemberExpression') {
    if (object.property.type === 'Identifier' && object.property.name === 'not') notNode = object
    object = object.object
  }
  if (object.type !== 'CallExpression' || !isExpectCallee(object.callee)) return null
  return { call, callee, notNode }
}

function playFunction(annotation) {
  if (!annotation) return null
  const node = annotation.type === 'ObjectProperty' ? annotation.value : annotation
  return ['ArrowFunctionExpression', 'FunctionExpression', 'ObjectMethod'].includes(node.type)
    ? node
    : 'not-inline'
}

const lineOf = (code, offset) => code.slice(0, offset).split('\n').length

function planFlip(csfTools, file, exportName, code, index) {
  const { csf } = parseStoryFile(csfTools, file, code)
  const story = csf._stories[exportName]
  if (!story) throw new InputError(`${file}: no story exported as ${exportName}`)
  const play = playFunction(csf._storyAnnotations?.[exportName]?.play)
  const base = { file, exportName: index ? `${exportName}@${index}` : exportName, testName: story.name }
  if (!play && csf._metaAnnotations?.play) return { ...base, result: 'flip by hand', reason: 'play set on the meta' }
  if (!play) throw new InputError(`${file}#${exportName}: the story has no play of its own (one inherited through .extend is flipped by hand)`)
  if (play === 'not-inline') return { ...base, result: 'flip by hand', reason: 'play is not written inline' }
  const chains = []
  walk(play, (node, ancestors) => {
    const chain = expectChain(node)
    if (chain) chains.push({ ...chain, insideWaitFor: ancestors.some(isWaitForCall) })
  })
  if (chains.length === 0) return { ...base, result: 'flip by hand', reason: 'no expect in the play body' }
  chains.sort((a, b) => a.call.start - b.call.start)
  if (index !== undefined && (index < 1 || index > chains.length)) {
    throw new InputError(`${file}#${exportName}: @${index} out of range, the play has ${chains.length} expect(...)`)
  }
  const last = chains[(index ?? chains.length) - 1]
  const edit = last.notNode
    ? { start: last.notNode.object.end, end: last.notNode.end, text: '' }
    : { start: last.callee.object.end, end: last.callee.object.end, text: '.not' }
  const before = code.slice(last.call.start, last.call.end)
  const after =
    code.slice(last.call.start, edit.start) + edit.text + code.slice(edit.end, last.call.end)
  return {
    ...base,
    edit,
    line: lineOf(code, last.call.start),
    before,
    after,
    insideWaitFor: last.insideWaitFor,
    result: 'flipped'
  }
}

function applyEdits(code, edits) {
  let output = code
  for (const edit of [...edits].sort((a, b) => b.start - a.start)) {
    output = output.slice(0, edit.start) + edit.text + output.slice(edit.end)
  }
  return output
}

function runVitest(runner, project, files, outputFile, logFile) {
  const quoted = files.map((file) => `'${file.replaceAll("'", "'\\''")}'`).join(' ')
  const command = `${runner} --project='${project}' --reporter=json --outputFile='${outputFile}' ${quoted}`
  const run = spawnSync(command, { shell: true, encoding: 'utf8', maxBuffer: 1 << 28 })
  writeFileSync(logFile, `$ ${command}\n${run.stdout ?? ''}\n${run.stderr ?? ''}`)
  if (!existsSync(outputFile)) return null
  return JSON.parse(readFileSync(outputFile, 'utf8'))
}

function statusOf(report, file, testName) {
  if (!report) return 'not run'
  const result = report.testResults?.find((entry) => path.resolve(entry.name) === file)
  const test = result?.assertionResults?.find((entry) => entry.title === testName)
  return test?.status ?? 'not run'
}

const short = (text) => text.replace(/\s+/g, ' ').slice(0, 90)

function printTable(rows) {
  console.log('| File | Export | Line | Flip | Result |')
  console.log('| --- | --- | --- | --- | --- |')
  for (const row of rows) {
    const flip = row.after ? `\`${short(row.before)}\` → \`${short(row.after)}\`` : row.reason
    console.log(`| ${path.relative(process.cwd(), row.file)} | ${row.exportName} | ${row.line ?? '—'} | ${flip} | ${row.result} |`)
  }
}

function parseArgs(argv) {
  const options = { runner: 'npx vitest run', baseline: true, dryRun: false, selfTest: false, targets: [] }
  for (let index = 0; index < argv.length; index += 1) {
    const arg = argv[index]
    if (arg === '--project') options.project = argv[++index]
    else if (arg === '--runner') options.runner = argv[++index]
    else if (arg === '--no-baseline') options.baseline = false
    else if (arg === '--dry-run') options.dryRun = true
    else if (arg === '--self-test') options.selfTest = true
    else if (arg === '--help') options.help = true
    else options.targets.push(arg)
  }
  return options
}

async function selfTest(csfTools) {
  const here = path.dirname(fileURLToPath(import.meta.url))
  const expected = {
    PlainExpect: ['flipped', '.not.toHaveBeenCalledOnce'],
    NegatedExpect: ['flipped', 'expect(args.onClick).toHaveBeenCalled()'],
    ExpectInsideWaitFor: ['flipped', '.not.toBeVisible', true],
    OnlyHelper: ['flip by hand', null]
  }
  let failed = 0
  const indexed = [['NegatedExpect', 1, '.not.toBeVisible']]
  for (const fixture of ['flip-fixture-csf3.stories.tsx', 'flip-fixture-csf4.stories.tsx']) {
    const file = path.join(here, 'fixtures', fixture)
    const code = readFileSync(file, 'utf8')
    for (const [exportName, [result, needle, insideWaitFor = false]] of Object.entries(expected)) {
      const plan = planFlip(csfTools, file, exportName, code)
      const ok =
        plan.result === result &&
        (needle === null || (plan.after.includes(needle) && plan.insideWaitFor === insideWaitFor))
      if (!ok) failed += 1
      console.log(`${ok ? 'ok  ' : 'FAIL'} ${fixture} ${exportName}: ${plan.result}${plan.after ? ` → ${short(plan.after)}` : ''}`)
    }
    for (const [exportName, index, needle] of indexed) {
      const plan = planFlip(csfTools, file, exportName, code, index)
      const ok = plan.result === 'flipped' && plan.after.includes(needle)
      if (!ok) failed += 1
      console.log(`${ok ? 'ok  ' : 'FAIL'} ${fixture} ${exportName}@${index}: ${plan.result} → ${short(plan.after)}`)
    }
  }
  return failed === 0 ? 0 : 1
}

async function main() {
  const options = parseArgs(process.argv.slice(2))
  if (options.help) {
    console.log(usage)
    return 0
  }
  const csfTools = await loadCsfTools()
  if (options.selfTest) return selfTest(csfTools)
  if (options.targets.length === 0) throw new InputError(usage)
  if (!options.dryRun && !options.project) throw new InputError('--project is required (one theme project)')

  const plans = []
  const seen = new Set()
  const codeByFile = new Map()
  for (const target of options.targets) {
    const [rawFile, storyRef] = target.split('#')
    const [exportName, rawIndex] = (storyRef ?? '').split('@')
    if (!exportName) throw new InputError(`${target}: expected <file>#<Export>[@<n>]`)
    const index = rawIndex === undefined ? undefined : Number(rawIndex)
    if (index !== undefined && !Number.isInteger(index)) throw new InputError(`${target}: @<n> takes a whole number`)
    const file = path.resolve(rawFile)
    if (!existsSync(file)) throw new InputError(`not found: ${rawFile}`)
    const key = `${file}#${exportName}`
    if (seen.has(key)) throw new InputError(`${target}: one flip per story per run; run it again for another expect`)
    seen.add(key)
    if (!codeByFile.has(file)) codeByFile.set(file, readFileSync(file, 'utf8'))
    plans.push(planFlip(csfTools, file, exportName, codeByFile.get(file), index))
  }

  if (options.dryRun) {
    printTable(plans)
    return plans.some((plan) => plan.result === 'flip by hand') ? 2 : 0
  }

  const workDir = path.join(os.tmpdir(), `flip-plays-${process.pid}`)
  mkdirSync(workDir, { recursive: true })
  console.log(`Copies of the files before the flip (removed after a verified restore): ${workDir}`)
  const files = [...codeByFile.keys()]
  const backups = files.map((file, index) => {
    const copy = path.join(workDir, `${index}-${path.basename(file)}`)
    copyFileSync(file, copy)
    return { file, copy, hash: sha256(codeByFile.get(file)) }
  })
  const flipped = plans.filter((plan) => plan.result === 'flipped')

  if (options.baseline && flipped.length > 0) {
    const report = runVitest(options.runner, options.project, files, path.join(workDir, 'baseline.json'), path.join(workDir, 'baseline.log'))
    const failing = flipped.filter((plan) => statusOf(report, plan.file, plan.testName) !== 'passed')
    if (failing.length > 0) {
      for (const plan of failing) {
        const status = statusOf(report, plan.file, plan.testName)
        plan.result = status === 'failed' ? 'fails before the flip' : 'not run'
      }
      for (const plan of flipped) {
        if (plan.result === 'flipped') plan.result = 'not run (baseline failed elsewhere)'
      }
      for (const backup of backups) rmSync(backup.copy, { force: true })
      printTable(plans)
      console.log(`Run log: ${path.join(workDir, 'baseline.log')}`)
      return 1
    }
  }

  let restoreMismatch = false
  const restore = () => {
    for (const backup of backups) {
      copyFileSync(backup.copy, backup.file)
      if (sha256(readFileSync(backup.file, 'utf8')) !== backup.hash) {
        restoreMismatch = true
        console.error(`RESTORE MISMATCH: ${backup.file}; restore it from ${backup.copy}`)
      }
    }
  }
  const onSignal = (signal) => {
    restore()
    process.exit(signal === 'SIGINT' ? 130 : 143)
  }
  process.on('SIGINT', onSignal)
  process.on('SIGTERM', onSignal)

  let report
  try {
    for (const file of files) {
      const edits = flipped.filter((plan) => plan.file === file).map((plan) => plan.edit)
      if (edits.length > 0) writeFileSync(file, applyEdits(codeByFile.get(file), edits))
    }
    if (flipped.length > 0) {
      report = runVitest(options.runner, options.project, files, path.join(workDir, 'flipped.json'), path.join(workDir, 'flipped.log'))
    }
  } finally {
    restore()
  }

  for (const plan of flipped) {
    const status = statusOf(report, plan.file, plan.testName)
    plan.result = status === 'failed' ? 'proved' : status === 'passed' ? 'not proved' : 'not run'
    if (plan.result === 'not proved' && plan.insideWaitFor) plan.result = 'not proved (inside waitFor)'
  }
  printTable(plans)
  if (restoreMismatch) return 3
  const logsNeeded = flipped.some((plan) => plan.result === 'not run')
  if (!logsNeeded) rmSync(workDir, { recursive: true, force: true })
  else {
    for (const backup of backups) rmSync(backup.copy, { force: true })
    if (flipped.length > 0) console.log(`Run log: ${path.join(workDir, 'flipped.log')}`)
  }
  if (plans.some((plan) => plan.result.startsWith('not '))) return 1
  if (plans.some((plan) => plan.result === 'flip by hand')) return 2
  return 0
}

main().then(
  (code) => process.exit(code),
  (error) => {
    console.error(error instanceof InputError ? error.message : error)
    process.exit(4)
  }
)
