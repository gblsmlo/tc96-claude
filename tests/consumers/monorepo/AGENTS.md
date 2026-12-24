# AGENTS.md

<!-- One line: what this repo is. No folder map: agents read the repo themselves. -->

## Commands
- Install: `bun install`
- Dev: `bun run ...`
- Test what changed: `bun run test:changed` · One package: `bun test <package path>`
- Test all: `bun test`, run by CI (`TEST-08`)
<!-- `test:changed`: the root script of `TEST-10`. Until the project has it, write its scoped command here. -->
- Typecheck / lint: `bun run ...`

## Conventions
<!-- Only decisions the code does not show. -->
- TypeScript monorepo; Bun is the package manager and runner: install,
  scripts, tests. No npm, yarn or pnpm.
- Use the scripts in `package.json`. If a script you need does not exist,
  stop and say so.
- `bun install` keeps its cache: never clear it, use `--force` or reinstall
  from scratch without being asked.

## Gotchas
<!-- Misleading code: old patterns not to copy, folders that look unused but are not. -->

## Testing
- What must pass before a task is done; the scoped command per level.
- Level and writing rules: `docs/TESTING.md`.
- Feature files run on two runners, split by the `@ui` tag: `docs/TESTING.md`.

## Boundaries
- Always: the versions and compiler options of `docs/REQUIREMENTS.md`; changing one is a decision record.
- Always: ...
- Ask first: adding production dependencies, migrations, ...
- Never: commit secrets, edit generated files, ...

## Commits and PRs
- Message format, PR checklist.

## Which source wins
When two sources disagree, the higher one wins:
1. The person, in the chat.
2. Hooks and permissions.
3. This project's foundation (`docs/foundations/`), on what it defines, local changes included.
4. This project's stack guides (`docs/stack/`), maps, capability docs and specs: the more specific wins (`docs/README.md` § 3).
5. A skill or agent procedure, and the tc96 plugin's tool guides and skill rule catalogs.
6. Reference material and the plugin's own copy of a foundation.

A skill whose rules differ from this project's foundation (another major version, or a rule listed in `local-changes`) follows the project and reports the difference.

## References
<!-- Pointers to detail elsewhere, not the content itself. The docs structure: docs/README.md. -->
- Start here, which doc governs which decision: `docs/index.md`
- Architecture (layers, direction, boundaries): `ARCHITECTURE.md`
- Frontend map (layers, placement, state): `docs/FRONTEND.md`
- Foundations, the rules every map cites by ID (architecture, data flow, schemas, testing, accessibility, performance, documentation; versions): `docs/foundations/README.md`
- Words the docs use: `docs/foundations/glossary.md`
- How each tool in use applies them: `docs/stack/README.md`
- Versions of the runtime, tools and libraries, and the compiler options: `docs/REQUIREMENTS.md`
- Decisions taken since, and how to record one: `docs/decisions/`
- Client storage (query params, local storage, cookies; key registry): `docs/STORAGE.md`
- Testing (levels, where tests live and how they run; registries): `docs/TESTING.md`
- Storybook (story groups; registries): `docs/STORYBOOK.md`
- Quality (scale, dimensions; scoreboard, gaps, history): `docs/QUALITY_SCORE.md`
- Security (topics; registries): `docs/SECURITY.md`
- Reliability (practices; registries): `docs/RELIABILITY.md`
- Server-side data (stores, migrations, retention, backups): `docs/DATA.md`
- Operations (environments, config, deploy, rollback, flags, budgets): `docs/OPERATIONS.md`
- Capabilities (catalog and edges): `docs/capabilities/README.md`
- One capability (vertical, doors, features): `docs/capabilities/<c>.md`
- Feature specs: `docs/specs/<c>/`
- Apps, packages and folders: `docs/STRUCTURE.md`
- Workspace rules: `AGENTS.md` in each workspace

<!--
Writing rules:
- Under 200 lines (Anthropic); Codex stops loading at 32 KiB by default.
- Leave out: secrets, formatting/lint rules (CI owns them), multi-step
  procedures (skills), rules with no exceptions (hooks or deny rules),
  personal preferences, one-off tasks.
- Root file for repo-wide rules; one AGENTS.md per package for its own rules.
- New doc: `Status:` and `Applies to:` on top, a line in its folder's
  index.md and a row in the matrix of docs/index.md.
- Claude Code reads AGENTS.md only when no CLAUDE.md exists: put `@AGENTS.md`
  at the top of CLAUDE.md to share it.
-->
