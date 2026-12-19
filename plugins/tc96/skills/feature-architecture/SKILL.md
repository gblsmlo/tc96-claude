---
name: feature-architecture
description: 'Creates or audits the folder architecture of a repository or of one app cut by business capability (vertical slices, package by feature, modular monolith): the apps/ and packages/ tree, the units a new capability needs in every app (core package, store, API module, client feature folder), and each app folders outside its features (pages, layouts, config). Runs agents to inventory the tree, judge it against the ARCH-* rules and try to disprove each finding. Use it whenever someone asks whether the structure of a repo or of an app src/ is right, says features import each other internals or a layout knows a capability, wants to reorganize by domain, plans a move off controllers/services/repositories, starts or bootstraps a new monorepo, or needs a new capability, domain or bounded context, even if they never say architecture. Not for one feature inside an existing capability, or where a file goes inside a feature folder (feature-scaffold).'
tags:
  - skill
  - architecture
  - audit
  - scaffold
docs:
  - ../../docs/architecture/feature-architecture.md
rules:
  - ARCH
  - ARCH-APP
---

# feature-architecture

This skill looks after the **shape of the folders** in a repository organized by business capability. Its rules come from the project's own doc for each prefix in `rules:` (`docs/foundations/`), with the [Feature Architecture](../../docs/architecture/feature-architecture.md) note as the fallback when the project has none: every rule you cite is an ID from that doc (`ARCH-*`, `ARCH-APP-*`) or from a doc it delegates to (`MONO-*`, `REACT-ARCH-*`), and every tree you compare against is the governing tree its § 17 names for that scale. Citing the rule instead of your own taste is what makes a finding arguable and a created tree repeatable across repositories.

The target repository can override the note. Its `AGENTS.md` and `docs/ARCHITECTURE.md` record choices the note leaves open (whether the client data folder is `lib/` or `api/`, for example), and a repository that picked one name and uses it everywhere is consistent, not wrong. What counts as a finding is a second name for the same role, or an arrow pointing the wrong way.

## Two modes

Read the request and pick one. If it is unclear, ask once.

| Mode | Typical request | What you hand back |
| --- | --- | --- |
| **Audit** | "is our structure right?", "audit the folders", "plan the move to vertical slices" | findings ordered by severity, each challenged, and a staged plan. No file changes. |
| **Create** | "set up the monorepo", "add a billing capability", "the admin has no folder for contracts" | a tree the person approved, written to disk, with its boundaries proven by a failing check |

## What else to read, and when

| File | Gives you | Read it at |
| --- | --- | --- |
| Feature Architecture §§ 2, 3, 7, 8 | what a capability is, what a vertical is, the monorepo and app trees | steps 1 to 3 |
| same note §§ 11, 12 | the rules and antipatterns a finding cites | step 3 |
| same note § 13 | the boundary check: `bun lint` zones by default, Bun tests as complement, Biome or Sheriff as alternatives | step 3 (audit), step 5 (create) |
| same note § 17 | which tree governs each scale, and how to settle the places where the docs disagree | steps 1 and 3 |
| `references/briefs.md` | the exact brief for each agent, its model, and what it must return | steps 2 and 4 |
| `references/report.md` | the finding format, the severity order, the report outline | step 5 (audit) |
| project `docs/foundations/` and `docs/stack/` | the rules in force for the prefixes in `rules:`; the plugin note is the fallback | before the first step |

## Where this skill ends

Other skills own the neighboring jobs. Hand over instead of doing their work half-way, because each of them carries rules this one does not.

| Situation | Goes to |
| --- | --- |
| A feature inside a capability that already has its units, and where each file goes inside a feature folder | `feature-scaffold` |
| The capability's Zod contract, and where each schema lives | No skill: `docs/schema-first/README.md` (`SCH-*`). |
| Workspaces, lockfile, catalogs | `bun-workspace` |
| The CI gate that runs the boundary check | `ci` |
| A capability the person has not agreed to | stop and ask. Naming a capability is a product decision (`ARCH-03`), and a folder created on the spot becomes a boundary nobody chose. |
| A repository with one capability, or a prototype | say so, citing § 14 of the note, and create nothing. There the structure costs more than it returns. |
| The project's doc for a prefix in `rules:` has another major version, or lists the rule in `local-changes` | Follow the project and report the difference. |

## Steps

### 1. Read the target

Read `AGENTS.md`, `docs/ARCHITECTURE.md` (or `ARCHITECT.md`), the root `package.json` workspaces and scripts, and whatever checks import boundaries today: `bun lint` zones in `bunfig.toml`, Bun tests over the imports, a Biome config, Sheriff, or nothing. Name the scale of every unit: the monorepo, each server app, each client app. For a client app, check `feature-scaffold` step 0 for a matching profile, because a profile fixes folder names this skill would otherwise have to infer.

Then write down every name the repository has already chosen where the note allows several (§ 17, "Where the trees disagree"). From here on those choices are the rule. Doing this first stops you from reporting a deliberate choice as a finding.

### 2. Inventory with agents

Start one **inventory** agent per scale, all in the same message so they run in parallel, using `briefs.md` § 1. Each returns facts only: the tree, the capability keys, the doors and the import edges that cross a unit.

Agents are worth it here because a monorepo inventory is many directory listings whose detail you do not need to keep, only their result. On a small repository (one app, roughly under 50 source folders) the overhead is not worth it: read the tree yourself.

### 3. Compare with the governing tree

For each scale, set the inventory beside the governing tree of § 17 and walk the rules of § 11:

- **Keys.** Each capability has one key, spelled the same in every unit that serves it (`ARCH-01`). No folder is named after a feature, a ticket or a screen (`ARCH-02`). Each capability passes the four questions of § 2 (`ARCH-03`).
- **Units.** Each capability has the units its vertical needs, and no horizontal package (`services`, `types`, `common`) holds domain code (§ 12).
- **Doors.** Every unit is reached only through its `exports` or its `index.ts` (`ARCH-08`).
- **Direction.** The domain imports nothing technical, the generic layer knows no capability, the browser receives no infra, and apps import apps only as `type App` (`ARCH-04`, `ARCH-09`, `ARCH-12`, `MONO-03`).
- **App trees.** A server feature folder holds entry adapters only, and there is one composition root (`ARCH-APP-03`, `ARCH-APP-04`). A client's pages, layouts and `config/` follow § 8.2 (`ARCH-APP-08` to `ARCH-APP-10`).
- **Enforcement.** A check enforcing the boundaries of § 13 exists, in whatever tool the repository uses, and fails on a planted case (`MONO-11`). A boundary nobody checks drifts back within a few pull requests, so a missing gate is reported even when today's tree is clean.

In **create** mode this step produces the plan rather than findings: the governing tree filled in with the repository's keys and names, each line marked `new` or `exists`, in the same tree format as `feature-scaffold` step 3 so the two skills read alike. Show the tree and stop. Write nothing until the person approves it, because folders are cheap to draw and expensive to move once code depends on them.

### 4. Judge and disprove with agents

**Audit.** Start one **judge** agent per scale with briefs.md § 2. Give it the inventory and the rows of the note, never your own findings: an agent shown a conclusion tends to confirm it, and the point here is an independent read. Merge your findings with the judges'. Then start one **challenger** agent with briefs.md § 3, which tries to disprove every merged finding against the code. Drop a finding only when the challenger shows a `file:line` that refutes it. Keep a finding it could not check, marked *unverified*.

**Create.** After writing (step 5), start one **judge** agent to compare what is on disk with the approved tree and the rules of step 3.

### 5. Deliver

**Audit.** Write the report in the format of `report.md`: the verdict, the trees, the findings by severity with ID and `file:line`, then a staged plan that moves one capability per step and keeps the build green between steps (`MONO-10`). Change no file. An audit that edits as it goes leaves the person unable to review what was found versus what was done.

**Create.** Write in dependency order, so each typecheck tells you whether the previous step holds:

1. workspaces and each `package.json` door;
2. `packages/core/<c>`;
3. `packages/infra`;
4. the server app's `features/<c>/` and its mount in `app.ts`;
5. each client's `features/<c>/index.ts` and any generic folder it lacks;
6. the boundary rules of § 13 in the tool the repository already uses; with none, propose the default of § 13 (`bun lint` zones in `bunfig.toml`) and add it once the person agrees.

Create a folder only together with the first file that belongs in it. An empty folder announces structure that does not exist and invites someone to fill it for no reason. The files of an actual feature (a route, a screen) belong to `feature-scaffold`. Hand them over once the units exist.

Then prove it. Run each touched workspace's typecheck and the repository's boundary check in report-only mode, because a command that fixes before it reports proves nothing. For each boundary rule, plant one violation, watch it fail, and remove the plant.

Report the tree, each agent you ran (model, scale, result), each command with its time and outcome, and anything that did not run.

## Before you hand back

- Every finding or created folder points to a rule ID or a governing tree of § 17.
- The repository's own documented names were kept. A second name for one role was reported, not silently fixed.
- No capability was created without the person's yes.
- The judges never saw your findings. The challenger saw only the findings and the code.
- Audit: no file changed. Create: no empty folder, every boundary rule failed on its plant, and every plant is gone.
- Every agent you started has finished.

---

## Links

- [references/briefs.md](references/briefs.md)
- [references/report.md](references/report.md)
