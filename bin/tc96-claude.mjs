#!/usr/bin/env node
import {
  cpSync,
  existsSync,
  lstatSync,
  mkdirSync,
  readdirSync,
  readFileSync,
  readlinkSync,
  rmSync,
  symlinkSync,
  unlinkSync,
  writeFileSync,
} from 'node:fs'
import { homedir } from 'node:os'
import { basename, dirname, join, resolve } from 'node:path'
import { spawnSync } from 'node:child_process'
import { fileURLToPath } from 'node:url'

const ROOT = resolve(dirname(fileURLToPath(import.meta.url)), '..')
const SRC = join(ROOT, '.claude')
const SUPPORT_DIRS = ['hooks', 'docs', 'referencias']

const USAGE = `Usage:
  tc96-claude list
  tc96-claude install [selection] [options]

Selection (at least one is required, nothing is installed by default):
  --skills[=a,b]   skills, all of them or the named ones
  --agents[=a,b]   agents, all of them or the named ones
  --settings       merge the package permissions into settings.json
  --mcp            register the package MCP servers in the user scope

Scope:
  --global         install into ~/.claude (default)
  --local          install into ./.claude of the current project, plus
                   .mcp.json for --mcp and .gitignore entries

Options:
  --target <dir>   destination, overrides the scope's .claude directory
  --link           symlink to the package instead of copying (global only,
                   needs a persistent clone, not the npx cache)
  --no-support     do not install hooks, docs and referencias
  --force          replace what already exists at the destination
  --dry-run        print what would happen and change nothing
`

const fail = (message) => {
  console.error(`error: ${message}`)
  process.exit(1)
}

const parseSelection = (name, value) => {
  if (value === undefined) return null
  if (value === true) return 'all'
  const names = value.split(',').map((n) => n.trim()).filter(Boolean)
  if (names.length === 0) fail(`--${name}= needs at least one name`)
  return names
}

const parseArgs = (argv) => {
  const [command, ...rest] = argv
  const flags = {}
  for (let i = 0; i < rest.length; i++) {
    const arg = rest[i]
    if (!arg.startsWith('--')) fail(`unexpected argument: ${arg}`)
    const [key, inline] = arg.slice(2).split(/=(.*)/s)
    if (key === 'target') {
      flags.target = inline ?? rest[++i]
      if (!flags.target) fail('--target needs a directory')
    } else {
      flags[key] = inline ?? true
    }
  }
  return { command, flags }
}

const listNames = (dir, pick) =>
  readdirSync(join(SRC, dir), { withFileTypes: true })
    .filter(pick)
    .map((e) => e.name.replace(/\.md$/, ''))
    .sort()

const available = {
  skills: () => listNames('skills', (e) => e.isDirectory()),
  agents: () => listNames('agents', (e) => e.isFile() && e.name.endsWith('.md')),
}

const resolveNames = (kind, selection) => {
  const all = available[kind]()
  if (selection === 'all') return all
  const unknown = selection.filter((n) => !all.includes(n))
  if (unknown.length) fail(`unknown ${kind}: ${unknown.join(', ')} (see "tc96-claude list")`)
  return selection
}

const lstatOrNull = (path) => {
  try {
    return lstatSync(path)
  } catch {
    return null
  }
}

const copyFilter = (source) => !['__pycache__', '.DS_Store'].includes(basename(source))

const place = ({ source, dest, link, force, dryRun }, report) => {
  const existing = lstatOrNull(dest)
  if (existing) {
    const sameLink = existing.isSymbolicLink() && link && readlinkSync(dest) === source
    if (sameLink) return report.unchanged.push(dest)
    if (!force) return report.skipped.push(dest)
    if (!dryRun) {
      if (existing.isSymbolicLink()) unlinkSync(dest)
      else rmSync(dest, { recursive: true })
    }
  }
  if (!dryRun) {
    if (link) symlinkSync(source, dest)
    else cpSync(source, dest, { recursive: true, filter: copyFilter })
  }
  report.installed.push(dest)
}

const pruneDanglingLinks = (dir, { dryRun }, report) => {
  if (!existsSync(dir)) return
  for (const entry of readdirSync(dir)) {
    const path = join(dir, entry)
    const stat = lstatOrNull(path)
    if (!stat?.isSymbolicLink() || existsSync(path)) continue
    if (!/\/\.claude\/(skills|agents)\//.test(readlinkSync(path))) continue
    if (!dryRun) unlinkSync(path)
    report.pruned.push(path)
  }
}

const unionList = (a = [], b = []) => [...a, ...b.filter((x) => !a.includes(x))]

const mergeSettings = (target, { dryRun }, withMcp) => {
  const file = join(target, 'settings.json')
  const mine = existsSync(file) ? JSON.parse(readFileSync(file, 'utf8')) : {}
  const pkg = JSON.parse(readFileSync(join(SRC, 'settings.json'), 'utf8'))
  const merged = {
    ...mine,
    permissions: {
      ...mine.permissions,
      allow: unionList(mine.permissions?.allow, pkg.permissions?.allow),
      deny: unionList(mine.permissions?.deny, pkg.permissions?.deny),
    },
  }
  if (withMcp) {
    const enabled = JSON.parse(readFileSync(join(SRC, 'settings.json'), 'utf8')).enabledMcpjsonServers
    merged.enabledMcpjsonServers = unionList(mine.enabledMcpjsonServers, enabled)
  }
  if (dryRun) return `would merge permissions into ${file}`
  let backup = ''
  if (existsSync(file)) {
    backup = `${file}.${new Date().toISOString().replace(/[:.]/g, '-')}.bak`
    cpSync(file, backup)
  }
  writeFileSync(file, `${JSON.stringify(merged, null, 2)}\n`)
  return `merged permissions into ${file}${backup ? ` (backup: ${backup})` : ''}`
}

const registerMcp = ({ dryRun }, projectDir) => {
  const servers = JSON.parse(readFileSync(join(ROOT, '.mcp.json'), 'utf8')).mcpServers
  if (projectDir) {
    const file = join(projectDir, '.mcp.json')
    if (dryRun) return [`would merge MCP servers into ${file}`]
    const mine = existsSync(file) ? JSON.parse(readFileSync(file, 'utf8')) : {}
    const merged = { ...mine, mcpServers: { ...mine.mcpServers, ...servers } }
    writeFileSync(file, `${JSON.stringify(merged, null, 2)}\n`)
    return [`merged MCP servers into ${file}`]
  }
  return Object.entries(servers).map(([name, config]) => {
    if (dryRun) return `would register MCP server ${name}`
    const run = spawnSync(
      'claude',
      ['mcp', 'add-json', '--scope', 'user', name, JSON.stringify(config)],
      { encoding: 'utf8' },
    )
    if (run.error) return `MCP server ${name} not registered: claude CLI not found`
    const output = (run.stdout + run.stderr).trim()
    return run.status === 0 ? `registered MCP server ${name}` : `MCP server ${name}: ${output}`
  })
}

const GITIGNORE_ENTRIES = ['.claude/worktrees/', '.claude/settings.local.json']

const updateGitignore = (projectDir, { dryRun }) => {
  const file = join(projectDir, '.gitignore')
  const current = existsSync(file) ? readFileSync(file, 'utf8') : ''
  const lines = current.split('\n')
  const missing = GITIGNORE_ENTRIES.filter((entry) => !lines.includes(entry))
  if (missing.length === 0) return null
  if (dryRun) return `would add ${missing.join(', ')} to ${file}`
  const separator = current === '' || current.endsWith('\n') ? '' : '\n'
  writeFileSync(file, `${current}${separator}${missing.join('\n')}\n`)
  return `added ${missing.join(', ')} to ${file}`
}

const list = () => {
  console.log(`skills (${available.skills().length}):\n  ${available.skills().join('\n  ')}`)
  console.log(`\nagents (${available.agents().length}):\n  ${available.agents().join('\n  ')}`)
}

const install = (flags) => {
  const skills = parseSelection('skills', flags.skills)
  const agents = parseSelection('agents', flags.agents)
  const wantsSettings = flags.settings === true
  const wantsMcp = flags.mcp === true
  if (!skills && !agents && !wantsSettings && !wantsMcp) {
    console.error('nothing selected: pass --skills, --agents, --settings or --mcp\n')
    fail(USAGE)
  }

  if (flags.global === true && flags.local === true) fail('--global and --local are mutually exclusive')
  const isLocal = flags.local === true
  if (isLocal && flags.link === true) fail('--link is global only: a symlink committed to a project breaks for the team')
  const target = resolve(flags.target ?? (isLocal ? join(process.cwd(), '.claude') : join(homedir(), '.claude')))
  const projectDir = isLocal ? dirname(target) : null
  const common = { link: flags.link === true, force: flags.force === true, dryRun: flags['dry-run'] === true }
  const report = { installed: [], unchanged: [], skipped: [], pruned: [] }
  const notes = []

  const items = []
  if (skills) {
    for (const name of resolveNames('skills', skills)) {
      items.push([join(SRC, 'skills', name), join(target, 'skills', name)])
    }
  }
  if (agents) {
    for (const name of resolveNames('agents', agents)) {
      items.push([join(SRC, 'agents', `${name}.md`), join(target, 'agents', `${name}.md`)])
    }
  }
  if ((skills || agents) && flags['no-support'] !== true) {
    for (const dir of SUPPORT_DIRS) items.push([join(SRC, dir), join(target, dir)])
  }

  if (!common.dryRun) {
    if (skills) mkdirSync(join(target, 'skills'), { recursive: true })
    if (agents) mkdirSync(join(target, 'agents'), { recursive: true })
    if (items.length) mkdirSync(target, { recursive: true })
  }
  if (skills) pruneDanglingLinks(join(target, 'skills'), common, report)
  if (agents) pruneDanglingLinks(join(target, 'agents'), common, report)
  for (const [source, dest] of items) place({ source, dest, ...common }, report)

  if (wantsSettings) notes.push(mergeSettings(target, common, isLocal && wantsMcp))
  if (wantsMcp) notes.push(...registerMcp(common, projectDir))
  if (isLocal) {
    const gitignore = updateGitignore(projectDir, common)
    if (gitignore) notes.push(gitignore)
  }

  const prefix = common.dryRun ? '[dry-run] ' : ''
  console.log(`${prefix}scope: ${isLocal ? 'local' : 'global'}, target: ${target}`)
  for (const [label, paths] of [
    ['installed', report.installed],
    ['already in place', report.unchanged],
    ['pruned dangling link', report.pruned],
    ['skipped, already exists (use --force to replace)', report.skipped],
  ]) {
    for (const path of paths) console.log(`${prefix}${label}: ${path}`)
  }
  for (const note of notes) console.log(`${prefix}${note}`)
  console.log(
    `${prefix}done: ${report.installed.length} installed, ${report.unchanged.length} already in place, ${report.skipped.length} skipped`,
  )
}

const { command, flags } = parseArgs(process.argv.slice(2))
if (command === 'list') list()
else if (command === 'install') install(flags)
else if (!command || command === 'help' || flags.help) console.log(USAGE)
else fail(`unknown command: ${command}\n\n${USAGE}`)
