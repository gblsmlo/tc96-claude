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
│       ├── docs/                 # the origin of every foundation and stack guide (KNOW-12)
│       ├── evals/                # cases for claude plugin eval
│       ├── bench-evals/          # bench cases; solo-* run as a fullstack-solo session with run-solo.sh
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
│   │   ├── knowledge.txt         # plugin docs every new project receives, one path per line
│   │   └── docs/
│   │       ├── foundations/      # README.md only: the foundations in force; the files are projected
│   │       ├── stack/            # README.md only: the tools in use; the guides are projected
│   │       └── decisions/        # decision records
│   ├── single/                   # added on top of base for a single app: AGENTS.md,
│   │                             #   ARCHITECTURE.md, BACKEND.md, docs/specs/
│   ├── monorepo/                 # added on top of base for a monorepo: AGENTS.md,
│   │                             #   ARCHITECTURE.md, STRUCTURE.md, capability catalog
│   └── capability/               # one capability: docs/capabilities/__c__.md, docs/specs/__c__/
├── bin/
│   ├── install.sh                # links home/, writes settings, installs plugin
│   ├── new-project.sh            # copies templates/ into a project
│   ├── doctor.sh                 # checks this machine against the repo
│   ├── validate.sh               # the gate: JSON, skills, agents, links, rule IDs, templates, docs manifest, hooks, shell, manifests
│   └── lib.sh                    # shared by install.sh and doctor.sh
├── tests/
│   ├── smoke.sh                  # installs each consumer project and checks it
│   ├── hooks.sh                  # proves the file and scope type-check layers of the hooks (TOOL-12)
│   ├── push-guard.sh             # proves the push guard: default branch, forced push, --admin (GH-10, GH-13, GH-07)
│   ├── check-record.sh           # proves the check recorder: when a recorded pass is reused (TEST-11), one check at a time, the memory and time limits
│   ├── check-plan.sh             # proves the plan check of the delivery-plan skill: one unit per task, waits, waves (PLAN-12, PLAN-13)
│   ├── evidence.sh               # proves the evidence script of the claim-challenger skill
│   ├── browser.sh                # proves the browser script of the browser-inspector skill
│   ├── render-probe.sh           # proves the render probe of the react-perf-hunter skill
│   ├── audit-widget.sh           # proves the widget and the script of the web-audit skill
│   ├── audit-router.sh           # proves how the audit widget reads changes of route (router-audit)
│   ├── visual-consistency.sh     # proves the measures of the visual-consistency skill
│   ├── test-audit.sh             # proves the signals script of the test-audit skill
│   ├── audit.sh                  # runs the project-audit skill on known trees and compares its report
│   ├── fixtures/                 # legacy-monorepo and the expected reports of the audit
│   └── consumers/
│       ├── single/               # what new-project.sh must produce for a single app
│       └── monorepo/             # ... for --monorepo --capability=billing
├── docs/
│   ├── foundations/              # the rules of this repository's own layout: KNOW-*
│   └── reviews/                  # reviews pending or done, one file each
├── .github/
│   ├── ci/plan.json              # which jobs a change runs (tc96-ci-kit planner)
│   └── workflows/ci.yml          # plan, validate, workflows, ci-ok, release
├── AGENTS.md                     # rules for agents working in this repo
├── CLAUDE.md                     # only "@AGENTS.md"
├── CHANGELOG.md                  # written by the releases
├── release-please-config.json    # what a release reads and writes
├── .release-please-manifest.json # the last released version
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
| A discipline: its rules and reasons           | `plugins/tc96/docs/foundations/`    |
| How one tool applies the disciplines          | `plugins/tc96/docs/stack/<tool>/`   |
| Which docs every new project receives         | `templates/base/knowledge.txt`      |
| A project's own choices (capabilities, apps, names) | `templates/single/`, `monorepo/`, `capability/` |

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

- A normative rule is defined once, in a foundation, a stack guide or a skill's
  rules catalog, each declaring its prefixes in `defines:`. Skills, agents and
  hooks cite the ID and never restate the rule
  ([`KNOW-01`](docs/foundations/knowledge-layers.md)).
- A doc has one tracked position, its origin under `plugins/tc96/docs/`; a
  project's `docs/foundations/` and `docs/stack/` are projections of it
  (`KNOW-12`, `KNOW-13`).
- Inside a project, the project's projection wins over the plugin's origin; a
  skill that finds a different major version follows the project and reports
  it (`KNOW-02` to `KNOW-04`).
- What must happen every time is a hook, not an instruction (`KNOW-06`).
- Docs, descriptions and error messages follow
  [Writing](plugins/tc96/docs/foundations/writing.md) (`WRITE-*`).

### Plugin

Path: `plugins/tc96/`

- Only manifests live in `.claude-plugin/`. Skills, agents, commands, hooks
  and `.mcp.json` sit at the plugin root.
- Paths inside `hooks.json` and `.mcp.json` start with
  `${CLAUDE_PLUGIN_ROOT}`, never an absolute path.
- The version follows Semantic Versioning and only a release changes it, in
  `plugin.json` and `.release-please-manifest.json`. A change to the plugin
  never bumps it: see [Releases](#releases).
- `CHANGELOG.md` is never edited by hand: releases generate it.
- A release tag is `v<major>.<minor>.<patch>`, with no prefix (`GH-11` in
  [gh-rules.md](plugins/tc96/skills/git-ship/references/gh-rules.md)).
  `claude plugin tag` always writes `tc96--v<version>`, so it only checks:
  `claude plugin tag --dry-run plugins/tc96` confirms that `plugin.json` and
  the marketplace entry agree. The `release` job creates the tag.

### Releases

Path: `release-please-config.json`, `.release-please-manifest.json`, the
`release` job of `.github/workflows/ci.yml`

- After `ci-ok` passes on `main`, the job opens or updates one pull request,
  `chore(main): release <version>`, with the new version and the changelog.
  Merging it is the release: the next run on `main` creates the tag and the
  GitHub release.
- Only commits that touch `plugins/tc96/` count. Their type decides the
  version, from the last release on:

  | Commit                                   | Below 1.0 | From 1.0 on |
  | ---------------------------------------- | --------- | ----------- |
  | `!` or `BREAKING CHANGE:`, of any type   | minor     | major       |
  | `feat`                                   | minor     | minor       |
  | `fix`, `perf`, `revert`, `refactor`, `docs` | patch  | patch       |
  | `chore`, `ci`, `build`, `test`, `style`  | none      | none        |

- A squash merge of several commits counts as one, by the title of the pull
  request: the title carries the type of its most important change.
- A commit with `Release-As: <version>` in its body picks the version, such as
  the first `1.0.0`.
- The repository setting "Allow GitHub Actions to create and approve pull
  requests" must be on. The checks of the release pull request wait for
  "Approve workflows to run", because the default token opened it.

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
  return fast, except a check that runs once per task (the Stop hook), whose
  limit is its `timeout` in `hooks.json`.
- A hook blocks with exit code 2, or with exit 0 and a JSON `decision:
  "block"`, and a message that says what to do instead (`WRITE-10`).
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
- `.claude/settings.json` denies reading and writing `.env` files from the
  start, except `.env.example` and `.env.local`, and denies a forced push and
  a merge with `--admin` (`GH-13`, `GH-07`). Its `.env` patterns name every other
  first letter because a deny rule has no exception: `!` and `[^x]` do not
  negate, and matching ignores case, so `A-Z` would block both files again.
- `base/` holds what every project gets as is. A file that differs by kind
  of project, like `AGENTS.md` and `ARCHITECTURE.md`, has one version in
  `single/` and one in `monorepo/`, and none in `base/`. `monorepo/` also holds what only a
  monorepo has. `capability/` is one capability, with `__c__` in paths and
  `{{c}}` in text replaced by its key.
- `plugins/tc96/docs/README.md` (projected to `docs/README.md`) names every
  file of `base/`, `single/` and `monorepo/` in its layout trees; a file added
  or removed there changes the index in the same commit.
- A consumer project is self-contained: a template links only to files the
  project will have, or to public pages. The foundations and stack guides a
  project follows are projected from `plugins/tc96/docs/` into its
  `docs/foundations/` and `docs/stack/` by `bin/new-project.sh`, from the
  paths in `base/knowledge.txt`; each carries `version`, `origin` and
  `local-changes` in its frontmatter. `base/docs/foundations/` and
  `base/docs/stack/` hold only their `README.md`, a map of what is in force.
  From then on the project owns its
  projection and changes it through a decision record. `bin/validate.sh`
  fails on a relative link, in a template or a consumer, whose file does not
  exist.

### Scripts

Path: `bin/`

- Run on macOS bash 3.2: no associative arrays, no `mapfile`, no
  `readarray`.
- `install.sh` never deletes: whatever it replaces goes to
  `~/.claude/backups/tc96-claude/<timestamp>/`. It supports `--dry-run`.
- `install.sh` and `doctor.sh` read their targets from `lib.sh`, so they
  always check the same things.
- Every script passes `shellcheck`, the plugin's hook scripts included.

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
- `tests/audit.sh` runs the `project-audit` script on
  `tests/fixtures/legacy-monorepo` and on the monorepo consumer, compares each
  report with its `.expected` file, checks that the audit changes no file and
  that the skill's reference lists match the templates; `bin/validate.sh`
  runs it. After a template change, `tests/audit.sh --update` refreshes the
  lists and the reports, in the same commit.
- A template change runs `tests/smoke.sh --update` and commits the new
  consumer trees with it, so the diff shows what a new project gets.
- `tests/hooks.sh` builds Bun projects in a temporary folder and proves the
  type-check layers of `TOOL-12`: the file layer of `bun-format.sh`, the scope
  layer of `bun-verify.sh`, with and without a `test:changed` script
  (`TEST-10`), that it reuses a recorded pass and waits while a delivery is
  open (`TEST-11`), and that `bun check` at the root, the command of the project
  layer, finds what the scope left out. A project's own `test:changed`,
  pre-push and CI steps are not under test here.
  `bin/validate.sh` runs it; without a Bun that has `bun check`, it skips and
  says so.
- `tests/push-guard.sh` proves `hooks/block-push-default.py` on a git
  repository in a temporary folder: a push to the default branch by name, with
  no refspec or through the branch's configuration, a forced push and a merge
  with `--admin` are denied; a feature branch and `--force-with-lease` pass;
  `hooks.json` wires the one copy of the script for every session.
  `bin/validate.sh` runs it.
- `tests/check-record.sh` proves `hooks/check-record.py` (`TEST-11`) on a
  git repository in a temporary folder: a recorded pass is reused on the same
  code, and refused after a one-line change, a failing run, a wider command or
  another folder; an open delivery defers the stop hook until it is pushed or
  closed. `bin/validate.sh` runs it.
- `tests/check-plan.sh` proves `scripts/check_plan.py` of the skill
  `delivery-plan` on a plan in a temporary folder: a task of more than one
  unit, a wait the files do not ask for, a file read with no wait and a row
  with no file to read are refused (`PLAN-12` to `PLAN-14`), and `--waves`
  puts the tasks that wait for nothing in the first wave. `bin/validate.sh`
  runs it.
- `tests/evidence.sh` proves `scripts/evidence.sh` of the skill
  `claim-challenger`: masking, labels, and that only captures of the browser
  are copied. `bin/validate.sh` runs it.
- `tests/browser.sh` proves `scripts/browser.sh` of the skill
  `browser-inspector` on a local page with planted secrets: masking, the
  address limit, the source line of an error, and that nothing is left
  running. `bin/validate.sh` runs it; without Chrome it skips and says so.
  The first run downloads the pinned `chrome-devtools-mcp` into
  `~/.cache/tc96`.
- `tests/render-probe.sh` proves the render probe of the skill
  `react-perf-hunter` on a small React page with planted defects, in a
  development and a production build. `bin/validate.sh` runs it; without
  Chrome, or when React cannot be installed, it skips and says so.
- `tests/audit-widget.sh` proves the widget, the script and the report of the
  skill `web-audit` on pages with planted defects and a strict content policy:
  each metric, each finding, React commits by route, and that the widget does
  not measure itself. `bin/validate.sh` runs it; without Chrome, or when React
  cannot be installed, it skips and says so.
- `tests/audit-router.sh` proves the commands of the skill `router-audit` on a
  production build with TanStack Router: the list of routes, the time from the
  click to the content, guard, loader and code apart, and preload.
  `bin/validate.sh` runs it; without Chrome, or when the router cannot be
  installed, it skips and says so.
- `tests/visual-consistency.sh` proves `scripts/measure.sh` of the skill
  `visual-consistency` on a local page with planted defects: uneven cards, parts
  and trailing icons out of line, a value off the scale, and the fixed versions
  measured as aligned. `bin/validate.sh` runs it; without Chrome it skips and
  says so.
- `tests/test-audit.sh` proves `scripts/signals.sh` of the skill `test-audit` on
  a git repository in a temporary folder with planted signals: fixes in the
  history, tests of each size, a skipped and a silent test, a CI step that
  cannot fail, and that no file changes. `bin/validate.sh` runs it.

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
following `docs/README.md` (from `plugins/tc96/docs/README.md`).

## Changing the harness

| Task                                      | Command                           | Expected time    |
| ----------------------------------------- | --------------------------------- | ---------------- |
| Validate JSON, skills, links, rule IDs, one definer per ID, templates, the docs manifest, shell, manifests | `bin/validate.sh`                 | under 60 s       |
| Preview the install                       | `bin/install.sh --dry-run`        | under 5 s        |
| Install on this machine                   | `bin/install.sh`                  | under 30 s       |
| Check this machine                        | `bin/doctor.sh`                   | under 10 s       |
| Check consumers and that the plugin loads | `tests/smoke.sh --plugin`         | under 15 s       |
| Prove the type-check layers of the hooks  | `tests/hooks.sh`                  | under 10 s       |
| Prove the push guard                      | `tests/push-guard.sh`             | under 5 s        |
| Prove the check recorder                  | `tests/check-record.sh`           | under 10 s       |
| Prove the plan check                      | `tests/check-plan.sh`             | under 5 s        |
| Prove the evidence script                 | `tests/evidence.sh`               | under 5 s        |
| Prove the browser script (needs Chrome)   | `tests/browser.sh`                | under 20 s       |
| Prove the render probe (needs Chrome)     | `tests/render-probe.sh`           | under 20 s       |
| Prove the audit widget (needs Chrome)     | `tests/audit-widget.sh`           | under 40 s       |
| Prove the changes of route (needs Chrome) | `tests/audit-router.sh`           | under 90 s       |
| Prove the consistency measures (needs Chrome) | `tests/visual-consistency.sh` | under 20 s       |
| Prove the signals of the test audit       | `tests/test-audit.sh`             | under 5 s        |
| Rebuild the committed consumers           | `tests/smoke.sh --update`         | under 5 s        |
| Check the project audit on known trees    | `tests/audit.sh`                  | under 5 s        |
| Run skill evals                           | `claude plugin eval plugins/tc96` | depends on cases |
| Run one `fullstack-solo` bench case (a paid session) | `plugins/tc96/bench-evals/run-solo.sh <case>` | about 8 min |

History: [`CHANGELOG.md`](CHANGELOG.md).
