---
name: mono-write
description: 'Writes one business feature into a TypeScript monorepo cut by capability (apps/, packages/core/<c>, packages/infra): names the capability that owns it, draws the nodes it touches, writes contract, rule, refusal, gateway, use-case, store, route, refusal map and client call inside that one vertical, then checks import direction and doors. Use when someone asks to add, build or implement a feature, endpoint, use-case or business rule in a monorepo with packages/core, or asks where new code goes ("which package does this go in", "add cancel contract to the api and the admin", "billing needs to know if the contract is active"). Not for auditing or reviewing structure or a diff (mono-review), a capability the product owner has not approved, a single-app project, or the inside of a client app (pages, layouts, components).'
tags:
  - skill
  - architecture
  - monorepo
  - feature
rules:
  - ARCH@^1
  - ARCH-APP@^1
  - DF-MONO@^1
  - SCH@^1
---

# mono-write

A feature is a change confined to one capability's vertical: it adds files and exports to units that already carry the capability's key, and never gets a folder of its own. The costly mistakes are structural (an import pointing the wrong way, a rule inside an app, a second spelling of the key) because every later feature builds on them. This skill puts each piece of the feature in its unit and proves the direction held.

The rules live in the project's `docs/`; the plugin's copy under `${CLAUDE_SKILL_DIR}/../../docs/` is read only when the project has no such file. The placement table below covers most features; open a doc section when the feature touches something it does not cover, and cite the IDs you applied.

## References

| File | Holds | Read at |
| --- | --- | --- |
| [Feature Architecture](../../docs/foundations/feature-architecture.md) | § 2 the four questions, § 7 the tree and the capability package, § 8 the app scale, § 10 one capability reaching another, § 11 the `ARCH-*` rows | steps 2 to 4 |
| [Worked example](../../docs/foundations/feature-architecture-example.md) | § 9 the landing table; § 17 where the trees disagree | step 3 |
| [Mental model](../../docs/foundations/feature-architecture-mental-model.md) | § 2 the file of each node, § 3 the edges | steps 3, 5 |
| [Data Flow, monorepo](../../docs/foundations/data-flow-monorepo.md) | the contract, use-case, store, route and refusal map; `DF-MONO-*` | step 4 |
| [Schema First](../../docs/foundations/schema-first.md) | § 11, the `SCH-*` rows | step 4 |
| [Examples](references/examples.md) | the code of each node of one feature, each section naming its rules | step 4, the section of each node written |

## When this skill stops or hands over

| Case | Do |
| --- | --- |
| The root `package.json` has no `workspaces`, or the product has one capability | Stop: Feature Architecture § 14. Say so; write nothing. |
| No capability owns the feature's nouns | Stop and ask: "Is `<key>` a new capability? <the four questions, each yes or no>". Only on yes: create the whole vertical in one step (§ 7, "Grow, create or split") and add its row to `docs/capabilities/README.md`. |
| The feature changes the rules of two capabilities | The owner is the one whose contract or rules change (`ARCH-02`); the other changes only what the owner needs from its door. Both change: ask which one owns it. |
| The repository names a unit differently from the governing tree (`modules/<c>`, `api/` for `lib/`) | Follow `docs/STRUCTURE.md`, "Folders", column "Here", and the neighbors; list the difference under `Open`. |
| Existing code the feature does not touch breaks a rule | Leave it; list it under `Open`. |
| The feature needs a capability split or merged | Stop; propose the staged move, one pull request per step (§ 7). |
| The feature needs a screen | Write up to the client call; name the screen under `Open`. |
| Only "where does this go" | Answer with the table of step 3; write nothing. |

## Steps

1. **Read the rules and the map.** `grep -rlE "^defines: \[?(ARCH|DF-MONO|SCH)" docs`; read only `version:` and `local-changes` of the matches. A major other than the one in `rules:`, or a local change to a rule you apply: follow the project and note it under `Open`. Then read `docs/STRUCTURE.md`, `docs/capabilities/README.md`, `docs/capabilities/<c>.md` and the `AGENTS.md` of each workspace you will touch. List the workspaces (`workspaces` in the root `package.json`, then `ls apps packages/core packages/infra`) and take `<scope>` from their package names.
2. **Name the capability and the feature.** The key comes from the catalog or `packages/core/*`, spelled as it is there. The feature is one sentence: who does what, and how we know it is done. No "done when" in the request: ask for it.
3. **Draw the instance.** Walk the rows of the worked example § 9 in order and keep only the ones the feature touches:

   | Node | As-is (`file:line` or none) | To-be (path) | Change |
   | --- | --- | --- | --- |

   Below it: each edge the feature adds (from, to, through which door); each export added, public or private and why; each fact needed from another capability and how it arrives (port first, then the owner's door, never its data: § 10).
4. **Write inside out**, the contract first (`SCH-02`): contract → refusals → rules and their test → gateway → use-case and its test with an in-memory gateway → table and migration → store, with the drift test when the table changes (`SCH-09`) → route and refusal map with their test → wiring in `app.ts` → client call. Write each node in the shape of its section of the examples; a departure the project's docs require goes under `Open`. Follow the placement table and the style of the neighbor files. A file name repeats the key (`contracts.rules.ts`); a subfolder opens with its first file; no folder is named after the feature, a ticket or a screen (`ARCH-02`).
5. **Check direction and doors.** Each hit is read before it counts:

   ```sh
   # ARCH-04: only the shell, generic packages, the schema library, another capability's door
   grep -rhoE "from ['\"][^'\".][^'\"]*['\"]" packages/core/<c>/src | sort -u
   # ARCH-08: no hit may cross a workspace or skip an `exports` entry
   grep -rnE "from ['\"](@<scope>/[^'\"]+/src/|(\.\./){3,})" <touched files>
   # ARCH-12: no hit
   grep -rnE "from ['\"]@<scope>/(infra|api|core-[a-z-]+['\"])" apps/<client>/src | grep -v "import type"
   # ARCH-APP-03: no hit
   grep -rnE "from ['\"](drizzle-orm|@<scope>/infra)" apps/<server>/src/features
   # ARCH-11: no hit
   grep -rnE "process\.env|Bun\.env|import\.meta\.env" packages --include='*.ts'
   ```

   Then run the typecheck, lint and tests of the touched workspaces only, with the commands their `AGENTS.md` or `package.json` give.

## Placement

| Node | Goes in | Never in | Rule |
| --- | --- | --- | --- |
| Contract: body, view, the command's refusal union | `packages/core/<c>/src/<c>.contract.ts`, Zod by hand, door `./contract` | a schema derived from the table; an app | `ARCH-10`, `SCH-05`, `DF-MONO-02` |
| Business rule | `<c>.rules.ts`, pure | a route, a component, a store | `ARCH-APP-01` |
| Refusal | a typed value in `<c>.refusals.ts` | an HTTP status, a thrown framework error | `ARCH-APP-05` |
| Gateway | an interface in `<c>.gateways.ts`, door `./gateways` | an ORM or SDK import in `core` | `ARCH-04`, `ARCH-05` |
| Use-case | `<c>.use-cases.ts`, gateways as a parameter, authorizes before it writes | a module-level database client | `DF-MONO-03` |
| Table, migration | `packages/infra/database` (`src/schemas/<c>.ts`, `drizzle/`) | `core` | `ARCH-04` |
| Store | `packages/infra/database/src/<c>/<c>.store.ts`; version check and write in one statement; key and write in one transaction | another capability's tables | `ARCH-06`, `ARCH-07`, `DF-MONO-04`, `DF-MONO-05` |
| Route, job, webhook | `apps/<server>/src/features/<c>/<c>.routes.ts` (`.jobs.ts`, `.webhooks.ts`): validates with the contract, calls one use-case | a query, an ORM, an SDK | `ARCH-APP-03` |
| Refusal map | `apps/<server>/src/features/<c>/<c>.refusals.ts`: one status and one `reason` per refusal | the domain | `DF-MONO-06` |
| Wiring | `apps/<server>/src/app.ts` builds stores, providers and use-cases and passes them in | a module that builds its own | `ARCH-APP-04` |
| Configuration | the app's `env.ts`, passed to a package as a parameter | `process.env` in a package | `ARCH-11` |
| Client call | `apps/<client>/src/features/<c>/lib/`, through the one `treaty<App>`; types derived | a second client, a bare `fetch`, a hand-written payload type | `ARCH-APP-06`, `SCH-03`, `DF-MONO-07` |
| Client import of server code | `import type` from the API and `core`; values only from `@<scope>/core-<c>/contract` | `infra`; values from the domain's main entry | `ARCH-12` |
| A fact owned by another capability | a port in the consumer's `<c>.gateways.ts`, filled in `app.ts` | the owner's tables or `src/` files | `ARCH-07`, `ARCH-08` |
| A value two capabilities share | stays where it is until a third consumer, then `shell` | `shell` holding one capability's rule | `ARCH-13` |

## Report

```text
Feature: <who does what, done when> — capability <c>
Nodes: <node> — <path> — <added | changed> (<IDs>)
Edges: <from> → <to> through <door | port>
Doors: <export> — <public | private> — <why>
Checks: direction <rules> → <clean | hits>; typecheck <command> → <exit>; lint <command> → <exit>; tests <command> → <passed>/<failed>
Assumptions: <choices made without being asked>
Open: <questions; project rules that differ; existing findings left as they are>
```
