# Changelog

All notable changes to this project are documented here. The format follows
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/) and the plugin
follows [Semantic Versioning](https://semver.org/).

## [Unreleased]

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
