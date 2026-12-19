# Changelog

All notable changes to this project are documented here. The format follows
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/) and the plugin
follows [Semantic Versioning](https://semver.org/).

## [Unreleased]

### Changed

- Marketplace renamed from `tc96-claude` to `tc96`; the plugin id is now
  `tc96@tc96`.

### Added

- `templates/AGENTS.md` and `templates/DOCS.md`.

## [0.1.0] - 2026-12-19

### Added

- Marketplace `tc96-claude` with the empty `tc96` plugin (0.1.0).
- `home/` user scope, `machines/` overrides and `templates/` for new
  projects.
- `bin/install.sh`, `bin/doctor.sh` and `bin/validate.sh`.
- CI workflow that runs `bin/validate.sh`.
