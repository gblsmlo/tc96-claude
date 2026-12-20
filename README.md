# tc96-claude

The Claude Code harness for every machine: user rules and settings, a plugin
with shared skills, agents and hooks, and the starting files of new projects.
One repository, installed the same way everywhere.

## Principles

- **One source of truth.** Every machine reads its Claude Code setup from
  this repository. Nothing is configured by hand in `~/.claude` that is not
  also here.
- **Three scopes, kept apart.** User, plugin and project files never mix:
  each has its own folder, its own way of being installed and its own
  audience.
- **Plugins for what is shared.** Skills, agents, commands, hooks and MCP
  servers meant for more than one machine or repository ship as a versioned
  plugin, installed through a marketplace.
- **Install is safe to repeat.** Running the installer twice changes nothing
  the second time, and nothing it replaces is lost.
- **The same check everywhere.** `bin/validate.sh` is the gate on the
  laptop and in CI.

## Structure

```
tc96-claude/
├── .claude-plugin/
│   └── marketplace.json          # catalog: lists the plugins
├── plugins/
│   └── tc96/
│       ├── .claude-plugin/
│       │   └── plugin.json       # name, version, author
│       ├── skills/<name>/        # SKILL.md + references/ + scripts/
│       ├── agents/               # subagents, one <name>.md each
│       ├── commands/             # slash commands, one <name>.md each
│       ├── hooks/                # hooks.json + the scripts it calls
│       ├── .mcp.json             # MCP servers the plugin starts
│       ├── docs/                 # reference material the skills link to
│       ├── evals/                # cases for claude plugin eval
│       └── README.md
├── home/                         # linked into ~/.claude
│   ├── CLAUDE.md                 # rules for every project
│   ├── settings.json             # settings for every machine
│   ├── agents/                   # agents only the owner uses
│   └── output-styles/
├── machines/                     # per-machine settings overrides
│   └── <hostname>.settings.json
├── templates/                    # files a new project starts with
│   ├── base/                     # every project: CLAUDE.md, .claude/settings.json, docs/
│   │   └── docs/
│   │       ├── README.md         # index of the docs/ template structure
│   │       ├── foundations/      # the disciplines, copied into each project
│   │       ├── stack/            # how each tool applies them
│   │       └── decisions/        # decision records
│   ├── single/                   # added on top of base for a single app: AGENTS.md,
│   │                             #   ARCHITECTURE.md, BACKEND.md, specs/
│   ├── monorepo/                 # added on top of base for a monorepo: AGENTS.md,
│   │                             #   ARCHITECTURE.md, MONOREPO.md, capability catalog
│   └── capability/               # one capability: docs/capabilities/__c__.md, specs/__c__/
├── bin/
│   ├── install.sh                # links home/, writes settings, installs plugin
│   ├── new-project.sh            # copies templates/ into a project
│   ├── doctor.sh                 # checks this machine against the repo
│   ├── validate.sh               # the gate: JSON, skills, agents, links, rule IDs, shell, manifests
│   └── lib.sh                    # shared by install.sh and doctor.sh
├── tests/
│   ├── smoke.sh                  # installs each consumer project and checks it
│   └── consumers/
│       ├── single/               # what new-project.sh must produce for a single app
│       └── monorepo/             # ... for --monorepo --capability=billing
├── docs/
│   ├── foundations/              # rules the harness itself follows: KNOW-*, WRITE-*
│   └── reviews/                  # reviews pending or done, one file each
├── .github/workflows/validate.yml
├── AGENTS.md                     # rules for agents working in this repo
├── CLAUDE.md                     # only "@AGENTS.md"
├── CHANGELOG.md
└── README.md
```

### Scopes

| Scope   | Folder          | Installed by                                  | Reaches                       |
| ------- | --------------- | --------------------------------------------- | ----------------------------- |
| User    | `home/`         | `bin/install.sh` links it into `~/.claude`    | Every project on this machine |
| Plugin  | `plugins/tc96/` | `claude plugin install tc96@tc96`             | Every machine that installs it |
| Project | `templates/`    | Copied into a repository and committed there  | Everyone who clones that repository |

### Where a change goes

| Change                                        | Place                               |
| --------------------------------------------- | ----------------------------------- |
| Rule for every project on every machine       | `home/CLAUDE.md`                    |
| Setting for every machine                     | `home/settings.json`                |
| Setting for one machine                       | `machines/<hostname>.settings.json` |
| Agent only the owner uses                     | `home/agents/`                      |
| Skill, agent, command, hook or MCP to share   | `plugins/tc96/`                     |
| File every new project starts with            | `templates/`                        |
| Install or check logic                        | `bin/`                              |
| What a consumer project must end up with      | `tests/consumers/` (via `--update`) |
| Rule on how the harness writes or layers knowledge | `docs/foundations/`          |
| Discipline, or tool guide, that the plugin and projects share | `plugins/tc96/docs/`, then its copy in `templates/base/docs/` |
| Discipline that only projects have            | `templates/base/docs/foundations/`  |
| A project's own choices (capabilities, apps, names) | `templates/single/`, `monorepo/`, `capability/` |

### Doc layers

Each doc is written in one place, its origin; every other place cites it or
holds a copy of it. Each layer gets what its reader uses, and nothing it
repeats.

| Layer | Folder | Read by | Holds |
| --- | --- | --- | --- |
| Harness | `docs/foundations/` | whoever changes this repository | how the harness layers and writes knowledge (`KNOW-*`, `WRITE-*`) |
| Discipline origin | `plugins/tc96/docs/<discipline>/` (architecture, data-flow, schema-first) | skills and agents, on any machine | the rules of a discipline and their reasons |
| Tool guide origin | `plugins/tc96/docs/<tool>/` (react, tanstack, zod, drizzle, elysia, bun, testing) | skills and agents | how one tool applies the disciplines |
| Project foundation | `templates/base/docs/foundations/` | the project, once created | a copy of each discipline origin, plus the disciplines only projects have (testing, accessibility, performance, documentation) |
| Project stack | `templates/base/docs/stack/` | the project | a copy of the tool guides the project uses |
| Structure template | `templates/single/`, `monorepo/`, `capability/` | the project | the project's own choices, and an index of the rule IDs that points to its foundations |

Barriers between the layers:

- A discipline is written at its origin. Its copy in `templates/` changes in
  the same commit, and differs from the origin only by links and frontmatter
  (`KNOW-05`).
- A structure template cites rule IDs and section numbers; the rule text stays
  in the foundation (`KNOW-01`, `KNOW-07`).
- A procedure (order of decisions, self-check, finding format) belongs to a
  skill or agent, which cites the IDs it applies.
- A check a machine runs (lint, typecheck, `bin/validate.sh`) holds the
  enforcement; the tool guide says how to set it up (`KNOW-06`).
- Inside a created project, its copy wins over the plugin's (`KNOW-02`).

## Rules

### Everywhere

- No secrets, tokens or passwords in tracked files. MCP servers and hooks
  read them from environment variables (`${VAR}`).
- No machine-specific paths outside `machines/`.
- `.gitignore` keeps out `.env*`, `*.local.json` and
  `.claude/settings.local.json`.
- Code, identifiers, comments, commit messages and documents in English.

### Knowledge and rules

Path: `docs/foundations/`

- A normative rule is defined once, in a foundation, a tool guide or a skill's
  rules catalog, each declaring its prefixes in `defines:`. Skills, agents and
  hooks cite the ID and never restate the rule
  ([`KNOW-01`](docs/foundations/knowledge-layers.md)).
- Inside a project, the project's foundation wins over the plugin's copy; a
  skill that finds a different major version follows the project and reports
  it (`KNOW-02` to `KNOW-04`).
- What must happen every time is a hook, not an instruction (`KNOW-06`).
- Docs, descriptions and error messages follow
  [Writing](docs/foundations/writing.md) (`WRITE-*`).

### Plugin

Path: `plugins/tc96/`

- Only manifests live in `.claude-plugin/`. Skills, agents, commands, hooks
  and `.mcp.json` sit at the plugin root.
- Paths inside `hooks.json` and `.mcp.json` start with
  `${CLAUDE_PLUGIN_ROOT}`, never an absolute path.
- The version lives only in `plugin.json` and follows Semantic Versioning.
  Every change to the plugin bumps it and adds a `CHANGELOG.md` entry in
  the same commit.
- A release is tagged with `claude plugin tag plugins/tc96`, which checks
  that `plugin.json` and the marketplace entry agree.

### Skills

Path: `plugins/tc96/skills/<name>/`

- The folder name equals `name` in the `SKILL.md` frontmatter, in
  kebab-case.
- `description` says what the skill does and when to use it, so Claude can
  pick it without reading the body.
- `SKILL.md` holds the steps; long material goes to `references/`, runnable
  helpers to `scripts/`. References are linked from `SKILL.md`, one level
  deep.
- Every skill that changes behavior has cases in `plugins/tc96/evals/`.

### Agents

Path: `plugins/tc96/agents/`, `home/agents/`

- One file per agent, with `name` and `description` in the frontmatter.
- `tools` lists only what the agent needs; `model` is set only when the
  default is wrong for the job.
- An agent that other machines or repositories need goes in the plugin;
  `home/agents/` is for the owner's personal ones.

### Hooks

Path: `plugins/tc96/hooks/`

- `hooks.json` declares them; the scripts beside it are executable and
  return fast.
- A hook blocks only with exit code 2 and a message that says what to do
  instead.
- A hook never reaches the network unless that is its whole purpose.

### User scope

Path: `home/`

- Holds only what is personal to the owner; anything a teammate could reuse
  goes in the plugin.
- `home/CLAUDE.md` stays short: rules that apply to every project, nothing
  project-specific.

### Machines

Path: `machines/`

- One file per machine, named after `hostname -s`. Details in
  [`machines/README.md`](machines/README.md).
- An override holds only what differs. Objects merge with the base; arrays
  replace it.

### Templates

Path: `templates/`

- `AGENTS.md` is the project's rule file; `CLAUDE.md` only imports it, so
  every agent reads the same rules.
- `.claude/settings.json` denies reading `.env` files from the start.
- `base/` holds what every project gets as is. A file that differs by kind
  of project, like `AGENTS.md` and `ARCHITECTURE.md`, has one version in
  `single/` and one in `monorepo/`, and none in `base/`. `monorepo/` also holds what only a
  monorepo has. `capability/` is one capability, with `__c__` in paths and
  `{{c}}` in text replaced by its key.
- `base/docs/README.md` lists every file of `base/`, `single/` and
  `monorepo/`; a file
  added or removed there changes the index in the same commit.
- A consumer project is self-contained: a template links only to files the
  project will have, or to public pages. The disciplines a project follows
  are copied into `base/docs/foundations/`, and the guides of each tool into
  `base/docs/stack/`, each with `version`, `origin` and `local-changes` in its
  frontmatter. From then on the project owns its copy and changes it through
  a decision record. `bin/validate.sh` fails on a relative link, in a
  template or a consumer, whose file does not exist.

### Scripts

Path: `bin/`

- Run on macOS bash 3.2: no associative arrays, no `mapfile`, no
  `readarray`.
- `install.sh` never deletes: whatever it replaces goes to
  `~/.claude/backups/tc96-claude/<timestamp>/`. It supports `--dry-run`.
- `install.sh` and `doctor.sh` read their targets from `lib.sh`, so they
  always check the same things.
- Every script passes `shellcheck`.

### Consumer projects

Path: `tests/`

- A consumer is a project as `bin/new-project.sh` installs it, committed
  in `tests/consumers/<name>/`: `single` (no option) and `monorepo`
  (`--monorepo --capability=billing`). It is never edited by hand.
- `tests/smoke.sh` installs each one again into a temporary folder and
  compares it with the committed tree, file by file and line by line;
  `bin/validate.sh` runs it.
- `tests/smoke.sh --plugin` also starts `claude -p` in each consumer with
  `--plugin-dir plugins/tc96` and fails when the plugin, or one of its MCP
  servers, reports an error. It needs a logged-in `claude`, so CI leaves it
  out.
- A template change runs `tests/smoke.sh --update` and commits the new
  consumer trees with it, so the diff shows what a new project gets.

## New machine

Needs `git`, `jq` and the `claude` CLI.

```bash
git clone https://github.com/<owner>/tc96-claude.git ~/Workspaces/tc96-claude
```

```bash
~/Workspaces/tc96-claude/bin/install.sh --dry-run
```

```bash
~/Workspaces/tc96-claude/bin/install.sh
```

```bash
~/Workspaces/tc96-claude/bin/doctor.sh
```

`install.sh` links `home/CLAUDE.md`, `home/agents` and
`home/output-styles` into `~/.claude`, writes `settings.json`, adds the
`tc96` marketplace and installs `tc96@tc96`. Running it again changes
nothing that is already in place.

If a marketplace named `tc96` already points somewhere else, the install
stops and says how to remove it.

## New project

In the new project's folder, single app:

```bash
~/Workspaces/tc96-claude/bin/new-project.sh
```

Monorepo, with its first capabilities:

```bash
~/Workspaces/tc96-claude/bin/new-project.sh --monorepo --capability=billing,orders
```

One more capability later:

```bash
~/Workspaces/tc96-claude/bin/new-project.sh --capability=invoices
```

Existing files are kept unless `--force`; `--dry-run` previews and
`--target <dir>` picks another folder. Then fill in `AGENTS.md` and the docs,
following `docs/README.md`.

## Changing the harness

| Task                                      | Command                           | Expected time    |
| ----------------------------------------- | --------------------------------- | ---------------- |
| Validate JSON, skills, links, rule IDs, shell, manifests | `bin/validate.sh`                 | under 30 s       |
| Preview the install                       | `bin/install.sh --dry-run`        | under 5 s        |
| Install on this machine                   | `bin/install.sh`                  | under 30 s       |
| Check this machine                        | `bin/doctor.sh`                   | under 10 s       |
| Check consumers and that the plugin loads | `tests/smoke.sh --plugin`         | under 15 s       |
| Rebuild the committed consumers           | `tests/smoke.sh --update`         | under 5 s        |
| Run skill evals                           | `claude plugin eval plugins/tc96` | depends on cases |

History: [`CHANGELOG.md`](CHANGELOG.md).
