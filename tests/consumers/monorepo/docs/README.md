# docs/ — index

Index of the docs template structure. AGENTS.md stays short (about 100 lines)
and works as the table of contents; docs/ is the system of record: what an
agent cannot find in the repo does not exist for it, so decisions from Slack,
Google Docs or meetings land here as Markdown.

The templates are structure to fill in; what a discipline means lives in the
tc96 plugin's `docs/` and the templates link it.

## Single app

```
AGENTS.md                  # map: commands, boundaries, pointers into docs/
CLAUDE.md                  # only "@AGENTS.md"
ARCHITECTURE.md            # domains, layers, enforcement, the tc96 disciplines in force
.claude/settings.json      # denies reading .env files
docs/
├── README.md              # this index
├── index.md               # decision matrix: what you are deciding × architecture → doc
├── FRONTEND.md            # client apps: where each layer and each piece of state lives
├── STORAGE.md             # storage types in use; key registry
├── TESTING.md             # levels in use, by unit; registries
├── STORYBOOK.md           # story groups in use; registries
├── QUALITY_SCORE.md       # scale, dimensions; scoreboard, gaps, history
├── SECURITY.md            # topics in use; registries
└── RELIABILITY.md         # practices in use; registries
```

## Monorepo, feature-based

Everything in the single app, with its own `AGENTS.md`, plus:

```
AGENTS.md                  # the single app's, plus pointers to the files below
specs/
└── <c>/                   # one folder per capability
    ├── _template.md
    └── <slug>/            # one epic
docs/
├── MONOREPO.md            # apps, packages, folders
└── capabilities/
    ├── index.md           # catalog and edges between capabilities
    └── <c>.md             # one per capability: data, rules, vertical, doors, reaches, features
```

## Install

From a clone of tc96-claude, in the new project's folder:

| Project | Command |
|---|---|
| Single app | `bin/new-project.sh` |
| Monorepo | `bin/new-project.sh --monorepo` |
| Monorepo with capabilities | `bin/new-project.sh --monorepo --capability=billing,orders` |
| One more capability later | `bin/new-project.sh --capability=invoices` |

Existing files are kept unless `--force`; `--dry-run` shows the result first
and `--target <dir>` picks another folder. A capability key is a business
noun in lowercase, digits and dashes.

Decision records, execution plans, library references and generated files are
not part of this tree: the skills that write them decide where they go.

## Where the definitions live

| Subject | Source of truth |
|---|---|
| capability, feature, vertical, layers, boundaries, the folder trees | [Feature Architecture](https://github.com/gblsmlo/tc96-claude/blob/main/plugins/tc96/docs/architecture/feature-architecture.md) |
| layers of the data flow, the contract, reconcile | [Data Flow](https://github.com/gblsmlo/tc96-claude/blob/main/plugins/tc96/docs/data-flow/README.md), with [monorepo](https://github.com/gblsmlo/tc96-claude/blob/main/plugins/tc96/docs/data-flow/monorepo.md) and [BFF](https://github.com/gblsmlo/tc96-claude/blob/main/plugins/tc96/docs/data-flow/bff.md) |
| kinds of schema, where each lives, what derives from it | [Schema First](https://github.com/gblsmlo/tc96-claude/blob/main/plugins/tc96/docs/schema-first/README.md) |
| scoped local test runs | [test scope](https://github.com/gblsmlo/tc96-claude/blob/main/plugins/tc96/docs/testing/test-scope.md) |

## Rules

- Every doc but an index and a template starts with `Status:` and
  `Applies to:`. Status of a map or guide: draft, verified (matches the
  code) or outdated. Status of a spec: planned, active or shipped.
- A project can hold more than one architecture. `Applies to:` and the matrix
  in `docs/index.md` tell an agent which doc governs a decision; when two
  disagree, the more specific wins.
- A discipline the tc96 plugin owns is never copied into the project:
  `ARCHITECTURE.md` links it with the version the project follows, and the
  other docs cite its rules by ID.
- AGENTS.md points to docs; it never copies their content.
- Leave out what the code already says (file layout, signatures) and anything
  secret.
