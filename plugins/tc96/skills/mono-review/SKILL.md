---
name: mono-review
description: 'Reviews or audits a feature, a diff or a whole TypeScript monorepo cut by capability (apps/, packages/core/<c>, packages/infra) against the ARCH, ARCH-APP and DF-MONO rules: capability keys, folders named after features, import direction, doors, cross-capability reads and writes, rules inside apps, the composition root, refusal maps and what the browser imports. Returns findings with file:line, the quoted line and the rule ID, ordered by severity, and changes nothing. Use when someone asks to review, audit or check the architecture, boundaries or structure of a monorepo, a capability, a branch or a pull request ("is this PR in the right packages", "audit the contracts vertical", "does anything import infra from the admin"). Not for writing or fixing the feature (mono-write) or Zod schema details (zod).'
tags:
  - skill
  - architecture
  - monorepo
  - review
rules:
  - ARCH@^1
  - ARCH-APP@^1
  - DF-MONO@^1
  - SCH@^1
---

# mono-review

Judge a monorepo's structure against the rule rows of its docs: each finding is a quoted line, a rule ID and a confirmed reason; no file changes. The model is the target: a repository that differs from it is not wrong to follow, so a finding says what moves and where, one capability per step.

The rules live in the project's `docs/`; the plugin's copy under `${CLAUDE_SKILL_DIR}/../../docs/` is read only when the project has no such file.

## References

| File | Holds | Read at |
| --- | --- | --- |
| [Feature Architecture](../../docs/foundations/feature-architecture.md) | § 11 the `ARCH-*` and `ARCH-APP-*` rows with Severity; § 12 antipatterns; § 13 what a lint rule does not express | steps 4 to 6 |
| [Worked example](../../docs/foundations/feature-architecture-example.md) | § 17 the governing tree of each scale and where the trees disagree | step 3 |
| [Mental model](../../docs/foundations/feature-architecture-mental-model.md) | § 3 the edges, § 4 the public surface | steps 4, 5 |
| [Data Flow, monorepo](../../docs/foundations/data-flow-monorepo.md) | § 8 the `DF-MONO-*` rows | step 5 |
| [Schema First](../../docs/foundations/schema-first.md) | § 11 `SCH-05`, `SCH-09` | step 5 |
| [Examples](../mono-write/references/examples.md) | the code of each node of one feature, the shape a fix names | steps 5 and 6 |

## When this skill stops or hands over

| Case | Do |
| --- | --- |
| The root `package.json` has no `workspaces` | Stop after step 1; report `Verdict: stopped (not a monorepo)`. |
| Workspaces, but no `packages/core/` | Each layer missing from the governing tree of § 17 is one `ARCH-01` finding with its staged move; steps 4 and 5 run for the rules that still apply. |
| A question only ("may the admin import X") | Answer with the rule ID and the edge of the mental model § 3; no report. |
| Fix the findings | After the report: `mono-write`, one capability per step. |
| A Zod schema's own content | Out of scope: name the file under `Open` for `zod`. |
| The inside of a client app (pages, layouts, components, `config/`) | Out of scope: `ARCH-APP-08` to `ARCH-APP-10` go under `Not judged`. |
| No git | Scope: the files or folders named; the read-only check: `not run`. |

## Steps

1. **Read the rules and the map.** Keep `git status --short` for step 6. `grep -rlE "^defines: \[?(ARCH|DF-MONO|SCH)" docs`; read only `version:` and `local-changes` of the matches; a difference from `rules:`: follow the project, note it under `Open`. Read `ARCHITECTURE.md` ("Rule IDs", "Enforcement", "Decisions in force"), `docs/STRUCTURE.md` ("Folders", column "Here", wins over the governing tree), `docs/capabilities/README.md` and the root `package.json`. Take `<scope>` from the workspace names.
2. **Set the scope.** A diff or branch: `git diff --name-only <base>...HEAD`, `<base>` the one named, else `git merge-base HEAD main`; no `main`: ask "Which branch is the base?". A capability: every unit carrying its key. Else the whole repository. Note the capabilities and workspaces the scope touches.
3. **Map the verticals.** For each capability key in scope, list the unit in every layer: `ls -d packages/core/*/ packages/infra/database/src/*/ apps/*/src/features/*/ apps/*/src/modules/*/ 2>/dev/null`. Compare each column with the catalog and with the governing tree:
   - a key spelled two ways, or a unit missing from the catalog (`ARCH-01`);
   - a folder named after a feature, a ticket or a screen, or a capability that fails the four questions (`ARCH-02`, `ARCH-03`);
   - a horizontal package holding domain (`packages/services`, `packages/types`, `packages/common`) (`ARCH-01`, `ARCH-13`).
4. **Scan the edges.** Each hit is a candidate, not a finding. On a diff, run them on the changed files; on an audit, on the whole tree:

   ```sh
   # ARCH-04: what each domain package imports; anything outside the shell, generic packages, the schema library and another capability's door
   grep -rnoE "from ['\"][^'\".][^'\"]*['\"]" packages/core --include='*.ts'
   # ARCH-08: deep paths and relative paths across workspaces
   grep -rnE "from ['\"](@<scope>/[^'\"]+/src/|(\.\./){3,})" apps packages --include='*.ts' --include='*.tsx'
   # ARCH-09: the generic layer reaching a capability, infra or an app
   grep -rnE "from ['\"]@<scope>/(core|infra|api|admin|web)" packages/helpers packages/ui packages/env packages/vocabulary apps/*/src/http 2>/dev/null
   # ARCH-12: server runtime in a client (keep the hits without `import type`)
   grep -rnE "from ['\"]@<scope>/(infra|api|core-[a-z-]+['\"])" apps/<client>/src
   # ARCH-APP-03: storage in a server feature folder
   grep -rnE "from ['\"](drizzle-orm|postgres|pg|@<scope>/infra)" apps/<server>/src/features apps/<server>/src/modules 2>/dev/null
   # ARCH-APP-04: use-cases built outside the composition root
   grep -rnE "create[A-Z][A-Za-z]*UseCases\(" apps --include='*.ts' | grep -v "/app.ts:"
   # ARCH-APP-05: HTTP inside the domain
   grep -rnE "status:|HttpError|NotFoundError|from ['\"](elysia|hono)" packages/core --include='*.ts'
   # ARCH-APP-06: more than one typed client, or a bare fetch to the API
   grep -rnE "treaty<|fetch\(" apps/<client>/src
   # ARCH-APP-07: one client importing another
   grep -rnE "from ['\"]@<scope>/(admin|web)" apps/<client>/src
   # ARCH-06, ARCH-07: a store reaching another capability's tables
   grep -rnE "from ['\"][^'\"]*schemas/[a-z-]+['\"]" packages/infra/database/src
   # ARCH-10: a contract derived from a table
   grep -rnE "createSelectSchema|createInsertSchema|createUpdateSchema" packages/core
   # ARCH-11: the environment read in a package
   grep -rnE "process\.env|Bun\.env|import\.meta\.env" packages --include='*.ts'
   ```

5. **Check what no command catches.** Read the rule rows once (`grep -hE '^[|] .(ARCH|DF-MONO)-' <docs>`), then walk the files in scope for the rows § 13 lists under "What a lint rule does not express", plus: a business rule inside an app (`ARCH-APP-01`); a port declared outside `core` or wired outside `app.ts` (`ARCH-05`); a refusal missing from its command's contract (`DF-MONO-02`); a use-case that writes before it authorizes (`DF-MONO-03`); a version check read before the write (`DF-MONO-04`); an idempotency key outside the write's transaction (`DF-MONO-05`); a refusal with no status in `<c>.refusals.ts` (`DF-MONO-06`); a contract entry reaching beyond the schema library (`SCH-05`); a table change with no drift test (`SCH-09`). A read-only join recorded in a decision, with a comment that names it, is not an `ARCH-07` finding.
6. **Confirm, order and prove it.** For each candidate, open its rule's row and the section it cites, and confirm it against the code; unconfirmed: drop it. Order by the rule's Severity (critical, high, medium), then by file and line.

   | Check | How | Passes when |
   | --- | --- | --- |
   | Findings | each has `file:line`, the line quoted, an ID, its row read, a fix that names the target unit in the shape of its section of the examples | none without them |
   | Coverage | every workspace or file of step 2 is in `Findings` or `Pass` | none missing |
   | Read-only | `git status --short` at step 1 and now | the same |

## How to write a finding

```text
critical — `ARCH-04` — packages/core/contracts/src/contracts.use-cases.ts:3 — `import { eq } from 'drizzle-orm'`
The domain queries the database.
Fix: declare `findById` in contracts.gateways.ts; implement it in packages/infra/database/src/contracts/contracts.store.ts.
```

## Report

```text
Monorepo review: <scope>: <n> workspaces, <n> files; capabilities <keys>
Verticals: <c> — core <path | missing> · store <path | missing> · <app> <path | missing>
Findings: <severity> — <ID> — <file:line> — `<line>` — <what breaks the rule> — Fix: <target unit>
Pass: <workspace or file>
Checks: scan <hits> → <confirmed>; judged rows <IDs>; read-only <same | not run>
Not judged: ARCH-APP-08 to ARCH-APP-10 (inside a client app)
Open: <questions; project rules that differ; files for zod>
Verdict: <changes needed (<n> critical, <n> high, <n> medium) | pass | stopped (<why>)>
```
