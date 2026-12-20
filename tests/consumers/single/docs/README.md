# docs/ — index

Index of the docs structure. AGENTS.md stays short (about 100 lines) and works
as the table of contents; docs/ is the system of record: what an agent cannot
find in the repo does not exist for it, so decisions from chats, documents or
meetings land here as Markdown.

Everything an agent needs is inside this repository. Three kinds of doc, kept
apart:

- **Foundations** (`foundations/`) say what a rule means and why, for any
  stack. Maps cite them by rule ID.
- **Stack guides** (`stack/`) say how one tool applies a foundation.
- **Maps** (the other files) say where this project applies each rule, and
  hold its registries.

## Single app

```
AGENTS.md                  # map: commands, boundaries, pointers into docs/
CLAUDE.md                  # only "@AGENTS.md"
ARCHITECTURE.md            # domains, layers, enforcement, the foundations in force
.claude/settings.json      # denies reading .env files
specs/
└── _template.md           # one spec per feature: <feature>.md
docs/
├── README.md              # this index
├── index.md               # decision matrix: what you are deciding × architecture → doc
├── BACKEND.md             # server side: entry points, layers, outbound services
├── FRONTEND.md            # client apps: where each layer and each piece of state lives
├── DATA.md                # server-side stores; migrations, retention, backups
├── STORAGE.md             # client-side storage types in use; key registry
├── TESTING.md             # levels in use, by unit; registries
├── STORYBOOK.md           # story groups in use; registries
├── QUALITY_SCORE.md       # scale, dimensions; scoreboard, gaps, history
├── SECURITY.md            # topics in use; registries
├── RELIABILITY.md         # practices in use; registries
├── OPERATIONS.md          # environments, config, deploy, rollback, flags, budgets
├── decisions/
│   ├── README.md          # list of decision records
│   └── _template.md       # one record: NNNN-short-title.md
├── foundations/
│   ├── README.md          # foundations in force, versions, origin
│   ├── CHANGELOG.md       # what changed in each version, what to change to follow it
│   ├── glossary.md        # words the docs use, and the domain language
│   ├── documentation.md   # kinds of doc, headers, precedence, changing a foundation (DOC-*)
│   ├── writing.md         # frontmatter, stable IDs, self-contained sections, descriptions, errors (WRITE-*)
│   ├── architecture.md    # capability, feature, vertical, layers, boundaries, scales (ARCH-*)
│   ├── feature-architecture-mental-model.md  # the node and edge map a request is drawn on
│   ├── data-flow.md       # layers, trust boundary, contract, reconcile (DF-*)
│   ├── data-flow-monorepo.md  # contract package, API route, refusal map (DF-MONO-*)
│   ├── data-flow-bff.md   # the client's own server as the only door (DF-BFF-*)
│   ├── schema-first.md    # kinds of schema, one source, everything derived (SCH-*)
│   ├── testing.md         # levels, choosing one, doubles, scope (TEST-*)
│   ├── accessibility.md   # WCAG 2.2 AA target (A11Y-*)
│   └── performance.md     # Core Web Vitals, latency percentiles, budgets (PERF-*)
└── stack/
    ├── README.md          # tools in use, versions, guides
    ├── lint-enforcement.md  # bun lint, Biome, Sheriff for the boundaries
    ├── test-scope.md      # scoped local runs in a Bun monorepo
    ├── bun/
    │   ├── bun-tests.md   # entry point for bun test, routes to the six below
    │   ├── bun-tests-writing-and-assertions.md
    │   ├── bun-tests-lifecycle-and-isolation.md
    │   ├── bun-tests-mocks-and-time.md
    │   ├── bun-tests-dom-and-components.md
    │   ├── bun-tests-execution-and-configuration.md
    │   └── bun-tests-coverage-and-ci.md
    ├── react/
    │   └── react-feature-folder.md  # barrel, aliases, the route composes (REACT-ARCH-*)
    └── tanstack/
        └── tanstack-router-search-params.md  # query params as state
```

## Monorepo, feature-based

Everything in the single app but `BACKEND.md` and `specs/_template.md`, with
its own `AGENTS.md` and `ARCHITECTURE.md`, plus:

```
AGENTS.md                  # the single app's, plus pointers to the files below
ARCHITECTURE.md            # layers, enforcement, the foundations in force; no domains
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

Execution plans and generated files are not part of this tree: the tools that
write them decide where they go.

## Rules

How docs are written, ranked and changed:
[foundations/documentation.md](foundations/documentation.md) (`DOC-*`). In
short: a rule is defined once, in its foundation; a map cites it by ID; every
link stays inside the repository or points to a public page.
