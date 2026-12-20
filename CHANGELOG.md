# Changelog

All notable changes to this project are documented here. The format follows
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/) and the plugin
follows [Semantic Versioning](https://semver.org/).

## [Unreleased]

### Added

- `plugins/tc96/`: the skills, docs and hooks of the tc96 plugin source,
  with `defines:` in every rule home and `rules:` in the skills that cite IDs.
  Brought in unreviewed; `bin/validate.sh` fails on undefined rule IDs until
  `docs/reviews/2026-12-19-knowledge-layers.md` is done.
- `docs/reviews/`: the pending review of the knowledge-layers work, with the
  rules found defined twice.

- `templates/base/docs/foundations/writing.md`: the project's copy of Writing
  (`WRITE-*`), listed in the foundations index, the docs index and the
  foundations changelog.
- `bin/validate.sh` fails when a skill, agent or hook cites a rule ID that no
  definition home defines (`KNOW-11`). A foundation, a tool guide or a skill's
  rules catalog counts as a home only when its frontmatter has `defines:` with
  the ID's prefix; the foundations and stack guides of the templates declare it.
- `templates/base/docs/foundations/`: the disciplines copied into each
  project (Feature Architecture, its mental model, Data Flow with monorepo
  and BFF, Schema First, from tc96 plugin docs 0.9.0) plus new Testing,
  Accessibility, Performance, Documentation and a glossary, with a combined
  changelog. Each carries `version`, `origin` and `local-changes`.
- `templates/base/docs/stack/`: tool guides (lint enforcement split from
  Feature Architecture § 13, test scope, `bun test`, React feature folder,
  TanStack Router search params).
- `templates/base/docs/decisions/`, `DATA.md` and `OPERATIONS.md`;
  `templates/single/docs/BACKEND.md` and `templates/single/specs/_template.md`.
- `bin/validate.sh` fails on a relative link in a consumer project whose
  file does not exist.
- `docs/foundations/`: the harness's own foundations. Knowledge Layers
  (`KNOW-*`: one home per rule, in a foundation, a tool guide or a skill's
  rules catalog; precedence between docs, skills, agents, hooks and
  references; search over vector retrieval) and Writing (`WRITE-*`:
  frontmatter, stable IDs, self-contained sections, descriptions and error
  messages).

### Changed

- `templates/single/AGENTS.md` and `templates/monorepo/AGENTS.md` state which
  source wins when two disagree.
- Templates link only to files inside the project: every link to the tc96
  plugin on GitHub now points to `docs/foundations/` or `docs/stack/`.
- `ARCHITECTURE.md` moved from `base/` to one version in `single/` and one in
  `monorepo/`, so the single app no longer links to monorepo docs.
- The rules of `docs/README.md` and the precedence of `docs/index.md` moved to
  `foundations/documentation.md`; the installer section left `docs/README.md`.
- The architecture mental model is now Feature Architecture Mental Model:
  `plugins/tc96/docs/architecture/mental-model.md` and
  `templates/base/docs/foundations/architecture-mental-model.md` are renamed
  `feature-architecture-mental-model.md`, with a `title`, a new description
  and every link updated.

## [0.2.0] - 2026-12-19

### Changed

- Marketplace renamed from `tc96-claude` to `tc96`; the plugin id is now
  `tc96@tc96`.

### Added

- `templates/AGENTS.md` and `templates/DOCS.md`.
- `templates/` split into `base/` (every project), `single/` and `monorepo/`
  (added on top for each kind of project, each with its own `AGENTS.md`) and
  `capability/` (one capability), with the docs
  templates of tc96-claude 0.9.0. `templates/DOCS.md` is now
  `templates/base/docs/README.md`, the index of that structure.
- `bin/new-project.sh` copies the templates into a project: single app by
  default, `--monorepo`, and `--capability=a,b` to add capabilities and list
  them in the catalog.
- `bin/validate.sh` checks that the docs index lists every template file.
- `tests/smoke.sh` installs the `single` and `monorepo` consumer projects
  and compares them with the trees committed in `tests/consumers/single/`
  and `tests/consumers/monorepo/`; `bin/validate.sh` runs
  it. `--plugin` also checks that `claude -p --plugin-dir plugins/tc96`
  loads the plugin in each consumer.

## [0.1.0] - 2026-12-19

### Added

- Marketplace `tc96-claude` with the empty `tc96` plugin (0.1.0).
- `home/` user scope, `machines/` overrides and `templates/` for new
  projects.
- `bin/install.sh`, `bin/doctor.sh` and `bin/validate.sh`.
- CI workflow that runs `bin/validate.sh`.
