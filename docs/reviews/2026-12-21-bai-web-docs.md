---
title: Review — bai-web documentation, phase 1 of its adoption
kind: review
description: "Read-only review of bai-web (a single Vite + React SPA with a Bun BFF, not a monorepo) against the tc96 knowledge layers and the single-app template: its stack and shape, every tracked doc with its status (keep, merge, move, delete), the stale and duplicated rules, the delivery docs that belong on the Dotby board and the .gitignore lines that keep them out, the code findings left for later phases, and the decisions the person takes before the phase 1 pull request. Read before changing bai-web's AGENTS.md, README.md, REVIEW.md or docs/."
status: proposed
rules: [KNOW, WRITE, DOC]
---

# Review: bai-web documentation, phase 1

## Contents

1. Goal
2. What exists today
3. Findings on the docs
4. Target layout
5. What becomes of each doc
6. Delivery docs and .gitignore
7. Findings left for later phases
8. Phase 1 pull requests
9. Decisions
10. Acceptance criteria

## 1. Goal

Phase 1 of bai-web's evolution is its documentation: one index, one home per
rule, no stale path, no delivery doc. Specs, plans, bug write-ups and test
plans live on the Dotby board, never in the repository. Code changes are out of
phase 1; § 7 records them for later.

Read on 2026-12-21 from `~/www/c/bai/bai-os-workspace/bai-web`, branch
`master` at `28a27480e`.

## 2. What exists today

### Stack

| Concern | bai-web |
| --- | --- |
| Runtime, package manager | Bun 1.4.5 (`.bun-version`, `packageManager`, `Dockerfile`) |
| Client | React 19, Vite 8, React Compiler, TanStack Router (file routes) and Query, zustand, react-hook-form, zod 4, i18next, Tailwind 4 |
| UI kit | `@bai-os/ui` from git (`bai-os/bai-ui#v0.5.0`), about 918 importing files |
| BFF | `server/index.ts`, plain `node:http` run by Bun (no `Bun.serve`, no Elysia), 1524 lines: Vite middleware in dev, `dist/` in prod, `/api/gateway/*` proxy, OAuth flows |
| Auth | WorkOS (`server/auth/workos.ts`), sealed session cookie, token kept server-side |
| Flags, analytics | OpenFeature with a PostHog provider and OFREP; `posthog-node` server-side only |
| Tests | `bun test` only (guarded by `scripts/check-test-runner.ts`), ~1500 unit and DOM test files; Playwright in `e2e/` (25 specs) |
| Tooling | Biome, husky (commitlint, staged Biome, typecheck on pre-push), cz-git |
| CI | 8 workflows; `build-test.yml` runs lint, typecheck, build, sharded bun tests, Sonar; no workflow runs Playwright |

### Shape

A single app. `package.json` declares `workspaces: ["apps/*", "packages/*"]`,
but `apps/` does not exist. `packages/` holds two real packages
(`feature-flags`, `test-kit`), one config-only package (`config`) and two empty
untracked folders (`ui`, `patterns`). `src/` is layered `app / routes /
features / entities / shared / store`; `src/features/` has 27 folders and 2532
files.

### tc96 audit

`project-audit` (`audit.sh --target bai-web`) returns L0: 4 pass, 11 fail,
3 decide, 3 judge. The script assumes a monorepo; for bai-web the template that
applies is `single` (`ARCHITECTURE.md`, `docs/BACKEND.md`) on top of `base`,
and the checks `arch.catalog` (`packages/core/<c>`) do not apply.

```text
fail    install.agents      L1  AGENTS.md lacks the sections Boundaries, Which source wins, References
fail    install.claude      L1  no CLAUDE.md: create it with the single line @AGENTS.md
fail    install.size        L1  over 200 lines: AGENTS.md (200 lines)
decide  tool.formatter      L3  formats with biome.json, not Bun's formatter
decide  tool.githooks       L3  git hooks by husky, not lefthook
[...]
Level: L0 (Harness)
```

## 3. Findings on the docs

### 3.1 The index layer copies rules instead of pointing to them (`KNOW-01`, `KNOW-07`)

- `AGENTS.md` is 200 lines and holds 21 golden rules, the comment policy, git
  and delivery rules in full.
- `REVIEW.md` restates 7 of those rules in other words (`useEffect`, BFF
  client, query keys, thin routes, generated files, token in browser, barrels).
  `docs/TESTING.md` restates the test-id rule and the gate; `README.md`
  restates the layers and the bai-ui rule. 13 duplicated rules in total.
- No rule has an ID, so `REVIEW.md` cannot cite one and a reviewer cannot tell
  which copy wins.
- `CLAUDE.md` is gitignored (`.gitignore`), so the team has no shared
  `CLAUDE.md` importing `AGENTS.md`.

### 3.2 The docs describe a monorepo that does not exist

- `AGENTS.md:24` "The repo is a Bun workspace: `apps/` ships", while
  `README.md:45` says `apps/web` and `apps/server` "do not exist yet".
- `docs/architecture/monorepo.md` (187 lines, rules `MONO-01..09`) and
  `docs/architecture/workspace.md` (416 lines, verified on Bun 1.3.14 on
  2026-08-18, the repo now runs 1.4.5) are written for the `apps/` target.

### 3.3 Stale paths in tracked docs

| Doc | Points to | Real state |
| --- | --- | --- |
| `AGENTS.md:44` | `src/features/domains/api/domain-access.ts` | missing |
| `README.md:116-117`, `REVIEW.md:69` | `src/index.css`, `src/lib/utils.ts` | missing |
| `README.md:68-89` | tree of `src/entities/*`, `src/features/*` | does not match `ls` |
| `docs/feature-boundaries.md:16`, `docs/shell.md:43,51`, `docs/form-implementation-guide.md:35` | `src/components/ui/` | missing (primitives are in `@bai-os/ui`) |
| `docs/form-implementation-guide.md:13,17` | `domain-insert-form.tsx`, `agent-insert-form.tsx` | missing |
| `docs/ci-runner-capacity.md:32-165`, `docs/auth-workos-foundation.md:66-67` | `cicd-dev.yml`, `cicd-qa.yml`, `cicd-prd.yml` | replaced by `build-test`, `trunk-build`, `promote-artifact` |
| `docs/ui/theme.md:10-12`, `docs/ui/text.md:95` | `src/styles/*-colors.css`, `typography.css` | live in bai-ui |
| `docs/ui/sheet.md:77` | `chat/components/analytics-panel/` | missing |
| `docs/TESTING.md:282` | `src/shared/page-title` | `src/shared/utils/page-title.ts` |
| `docs/auth-workos-melhorias.md:166` | `.issues/auth-foundation-plan.md` | gitignored and missing |
| `src/features/domains/README.md:34` | `AGENTS.md#working-rules` | anchor missing |
| `src/features/auth/TEST-PLAN.md:19,26,68` | `e2e/auth.spec.ts`, `e2e/smoke.spec.ts`, three model tests | missing |

### 3.4 Delivery docs contradict the repo's own rule

`AGENTS.md:64-68` forbids specs, plans, bug write-ups, `TEST-PLAN.md` and
per-feature or per-component `README.md`, yet the index tracks
`docs/specs/` (9 files), `docs/bugs/` (1), two `TEST-PLAN.md`, 14 feature and
component READMEs, and three dated audits (`auth-architecture.md`,
`auth-workos-foundation.md`, `auth-workos-melhorias.md`, all 2026-08-11).

### 3.5 Other

- `docs/auth-workos-melhorias.md` is in Portuguese; the rest is English
  (`WRITE-12`).
- `docs/ui/*` documents bai-ui components; their source of truth is the bai-ui
  Storybook (`README.md:36`).
- `.agents/skills/workos-widgets/` has references but no `SKILL.md`;
  `AGENTS.md:171` says skills live in `bai-os/bai-skills`.
- Four auth docs and two auth READMEs overlap (`auth-architecture`,
  `auth-workos-foundation`, `auth-workos-melhorias`, `chat-auth-lifetime`,
  `server/auth/README.md`, `src/features/auth/README.md`).

## 4. Target layout

The `single` template of tc96 plus the `base` maps, without `docs/specs/` and
`docs/runs/` (Dotby owns them).

```text
AGENTS.md            index, < 200 lines: commands, where each thing is, precedence
CLAUDE.md            @AGENTS.md  (tracked)
README.md            setup and scripts for a person
REVIEW.md            review procedure; cites rule IDs, defines none
ARCHITECTURE.md      layers, direction, boundaries, the BFF, internal packages
docs/
  index.md           decision matrix (single-app column)
  FRONTEND.md        where client code goes: routes, features, entities, shared, store, forms, i18n, URL seams
  BACKEND.md         where BFF code goes: server/, auth, gateway proxy, primitives
  TESTING.md         levels, runners, naming
  SECURITY.md        auth, session, token, CSRF, redirect safety
  OPERATIONS.md      env, deploy, flags, CI runners, commit scopes
  REQUIREMENTS.md    versions of the runtime, tools and libraries
  decisions/         one record per choice (bun test over vitest, internal packages, BFF on node:http …)
  foundations/       projections from tc96 (schema-first, data-flow, data-flow-bff, writing, testing)
  stack/             one guide per tool with project rules (tanstack-router, react-hook-form, i18next, openfeature)
```

Rules get IDs by home: `WEB-*` (client, `FRONTEND.md`), `BFF-*`
(`BACKEND.md`), `SEC-*` (`SECURITY.md`). `AGENTS.md` and `REVIEW.md` cite
them.

## 5. What becomes of each doc

| Today | Action | Goes to |
| --- | --- | --- |
| `AGENTS.md` | rewrite as index | golden rules 1-18 to `FRONTEND.md` as `WEB-*`; rules 19-21 to `OPERATIONS.md` and `stack/`; git and delivery to `OPERATIONS.md`; comment policy stays |
| `README.md` | trim | setup, scripts, env; drop the tree and the layers |
| `REVIEW.md` | rewrite | procedure and routing, citing IDs |
| `docs/frontend-architecture.md`, `feature-boundaries.md`, `shell.md`, `view-url-request-seams.md`, `i18n-resource-organization.md` | merge | `FRONTEND.md` |
| `docs/form-implementation-guide.md` (677 lines) | cut to project decisions | `stack/react-hook-form.md` |
| `docs/tanstack-router-loading.md` | move | `stack/tanstack-router.md` |
| `docs/type-schema-ownership.md` | map against `foundations/schema-first.md` | `FRONTEND.md` section or `local-changes` |
| `docs/architecture/monorepo.md`, `workspace.md` | replace | `ARCHITECTURE.md` § internal packages + `decisions/` (the three package exceptions) |
| `docs/auth-architecture.md`, `auth-workos-foundation.md`, `chat-auth-lifetime.md`, `server/auth/README.md`, `src/features/auth/README.md` | merge | `SECURITY.md` + `BACKEND.md` § auth |
| `docs/auth-workos-melhorias.md` | delete | its open items as Dotby cards |
| `docs/FEATURE-FLAG.md` | move | `OPERATIONS.md` § flags or `stack/openfeature.md` |
| `docs/ci-runner-capacity.md`, `commit-scopes.md` | move, fix workflow names | `OPERATIONS.md` (`commitlint.config.ts` comment updated) |
| `docs/TESTING.md` | keep, fix stale lines | `docs/TESTING.md` |
| `docs/references/audit-*.md` (3) | decide (§ 9) | `REVIEW.md` checklists or `bai-skills` |
| `docs/ui/*` (4) | move | bai-ui Storybook |
| `server/primitives/README.md` | merge | `BACKEND.md` |
| `docs/specs/`, `docs/bugs/`, `src/features/*/TEST-PLAN.md` | delete | Dotby |
| 11 component READMEs (`src/components/layout/*`, `view-builder`), `src/features/domains/README.md` | decide (§ 9) | |
| `.agents/skills/workos-widgets/` | delete or move | `bai-skills` |

## 6. Delivery docs and .gitignore

`.issues/` and `.claude/` are already ignored. Lines to add:

```gitignore
# Delivery docs live on the Dotby board
docs/specs/
docs/bugs/
docs/plans/
docs/runs/
**/TEST-PLAN.md
```

`.gitignore` does not untrack files already in the index: the same pull
request runs `git rm` on them. `docs/runs/` covers the run folder the tc96
`fullstack-solo` agent writes. Ignoring the whole `.claude/` folder also keeps
out a shared `.claude/settings.json` (§ 9).

## 7. Findings left for later phases

Facts from the code; none is changed in phase 1.

- `server/index.ts` is 1524 lines; `server/` has 66 flat files. Inference: the
  BFF needs the `BACKEND.md` layout before any split, because nothing says
  today where a new handler goes.
- `workspaces` globs `apps/*` with no `apps/`; `packages/ui` and
  `packages/patterns` are empty folders.
- `vitest` stays in the catalog and nothing imports it.
- `overrides` pins `rollup` to 2.80.0 with Vite 8 on rolldown; no doc says why.
- About 1084 cross-feature import lines in `src/features/`, many through
  `index.ts` barrels, against golden rules 9 and "no barrels".
- `src/features/components/` is a feature named "components";
  `organization/` (245 files) and `organizations/` (2) coexist; `admin/` and
  `upload/` hold one file each.
- 7 path aliases (`@components`, `@features`, `@shared`, `@utils`, `@store`,
  `@styles` unused) against golden rule 14 "use `@/*`".
- `tsconfig.node.json` type-checks parts of `src/shared/`.
- No CI workflow runs Playwright.
- `server/fixtures/*.mjs` are JavaScript in a TypeScript repo.

## 8. Phase 1 pull requests

Each is docs only, no behavior change.

1. **Remove delivery docs.** `git rm` specs, bugs, the two `TEST-PLAN.md`,
   `auth-workos-melhorias.md`; add § 6 to `.gitignore`.
2. **Fix stale paths** of § 3.3 in place.
3. **Add the maps.** `ARCHITECTURE.md`, `docs/index.md`, `FRONTEND.md`,
   `BACKEND.md`, `SECURITY.md`, `OPERATIONS.md`, `REQUIREMENTS.md`,
   `decisions/`; merge the docs of § 5 into them with rule IDs.
4. **Rewrite the index.** `AGENTS.md` under 200 lines citing IDs, `REVIEW.md`
   citing IDs, `README.md` trimmed, tracked `CLAUDE.md`.

## 9. Decisions

| Key | Question | Default proposed |
| --- | --- | --- |
| `monorepo` | Is the `apps/web` + `apps/server` split still a goal? | No: drop `apps/*` and the `MONO-*` target; keep `packages/` as internal packages of one app, recorded in `decisions/` |
| `component-readmes` | Keep the 11 component API READMEs? | Fold the ones that describe props into the component's types; delete the rest |
| `audit-checklists` | Where do `docs/references/audit-*.md` go? | `bai-skills`, as review skills |
| `claude-folder` | Track `.claude/settings.json` and `CLAUDE.md`? | Yes, ignore only `.claude/settings.local.json`, `.claude/worktrees/`, `.claude/delivery-runs/` |
| `formatter`, `githooks` | Biome and husky, or Bun formatter and lefthook? | Keep Biome and husky; record it |

## 10. Acceptance criteria

- `AGENTS.md` and `CLAUDE.md` under 200 lines; `CLAUDE.md` is `@AGENTS.md`.
- Every normative rule has one ID and one home; `REVIEW.md`, `README.md` and
  `TESTING.md` define none.
- No tracked doc points to a missing path (checked by a link and path scan).
- `git ls-files docs/specs docs/bugs '*TEST-PLAN.md'` returns nothing.
- No doc says `apps/` exists or will exist unless `monorepo` decides so.
- Every tracked doc is in English.
