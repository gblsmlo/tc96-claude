# docs/ — recommended structure

AGENTS.md stays short (about 100 lines) and works as the table of contents.
docs/ is the system of record: what an agent cannot find in the repo does not
exist for it, so decisions from Slack, Google Docs or meetings land here as
Markdown.

Install it with `tc96-claude docs`. The files are in `templates/`: one
`ARCHITECTURE.md` and one `docs/` for every architecture. The templates are
structure to fill in; what a discipline means lives in `plugins/tc96/docs/`
and the templates link it.

```
AGENTS.md                  # map: commands, boundaries, pointers into docs/
ARCHITECTURE.md            # domains, layers, enforcement, the tc96 disciplines in force
specs/                     # --monorepo: feature specs, one folder per capability
└── <c>/                   # --capability=<c>
    ├── _template.md
    └── <slug>/            # one epic
docs/
├── index.md               # decision matrix: what you are deciding × architecture → doc
├── FRONTEND.md            # client apps: where each layer and each piece of state lives
├── MONOREPO.md            # --monorepo: apps, packages, folders
├── capabilities/          # --monorepo
│   ├── index.md           # catalog and edges between capabilities
│   └── <c>/               # --capability=<c>
│       └── <c>.md         # data, rules, vertical, doors, reaches, features
├── STORAGE.md             # storage types in use; key registry
├── TESTING.md             # levels in use, by unit; registries
├── STORYBOOK.md           # story groups in use; registries
├── QUALITY_SCORE.md       # scale, dimensions; scoreboard, gaps, history
├── SECURITY.md            # topics in use; registries
└── RELIABILITY.md         # practices in use; registries
```

- `tc96-claude docs`: single app. `--monorepo` adds `MONOREPO.md` and
  `capabilities/index.md`. `--capability=<key>` adds one capability's folder
  (and its `specs/<key>/`) and lists it in the catalog.
- Decision records, execution plans,
  library references and generated files are not part of this tree: the
  skills that write them decide where they go.

## Where the definitions live

| Subject | Source of truth |
|---|---|
| capability, feature, vertical, layers, boundaries, the folder trees | [Feature Architecture](plugins/tc96/docs/architecture/feature-architecture.md) |
| layers of the data flow, the contract, reconcile | [Data Flow](plugins/tc96/docs/data-flow/README.md), with [monorepo](plugins/tc96/docs/data-flow/monorepo.md) and [BFF](plugins/tc96/docs/data-flow/bff.md) |
| kinds of schema, where each lives, what derives from it | [Schema First](plugins/tc96/docs/schema-first/README.md) |
| scoped local test runs | [test scope](plugins/tc96/docs/testing/test-scope.md) |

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
