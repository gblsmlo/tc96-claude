---
title: Proposal — one position for each piece of knowledge
kind: review
description: "Why Feature Architecture is written in four places of this repository, the six faults that follow from it, and the proposed structure: one origin inside the plugin, the same layout in the plugin and in a project, projects filled by a script, and checks that fail on a second position. Read before moving a foundation, a tool guide or a template doc."
status: applied
rules: [KNOW, WRITE]
---

# Proposal: one position for each piece of knowledge

## Contents

1. The problem in one paragraph
2. Case study: where Feature Architecture is today
3. The six faults
4. The design
5. Feature Architecture after the change
6. Text to change in the harness docs
7. Checks that hold the design
8. Order of the change
9. Decisions for the owner
10. Open items outside this proposal

## 1. The problem in one paragraph

The harness has three scopes that each hold docs: the harness itself
(`docs/foundations/`), the plugin (`plugins/tc96/docs/`) and the project
templates (`templates/`). A discipline such as Feature Architecture is needed
in two of them, so it is written in the plugin and copied by hand into the
templates. The repository says the two "differ only by links and frontmatter"
(`README.md`, "Barriers between the layers"). They do not, nothing checks that
they do, and the docs that describe the layers disagree on which of the two is
the copy.

## 2. Case study: where Feature Architecture is today

Measured on 2026-12-19, branch `chore/remove-0.9.0-skills`.

| # | Position | Lines | What it is |
| --- | --- | --- | --- |
| 1 | `plugins/tc96/docs/architecture/feature-architecture.md` | 1,215 | The origin. `defines: [ARCH, ARCH-APP]`, no `version`. |
| 2 | `templates/base/docs/foundations/architecture.md` | 985 | The hand copy, under another file name. `defines: [ARCH, ARCH-APP]`, `version: 1.0.0`. |
| 3 | `templates/base/docs/stack/lint-enforcement.md` | 245 | § 13 of the origin, moved out of the copy only. |
| 4 | `tests/consumers/single/docs/foundations/architecture.md` | 985 | Generated from 2 by `tests/smoke.sh --update`. |
| 5 | `tests/consumers/monorepo/docs/foundations/architecture.md` | 985 | Generated from 2. |
| 6 | `templates/monorepo/ARCHITECTURE.md`, "Rule IDs" | 23 rows | Every `ARCH-*` ID with a subject and a verification, both also in § 11 of the origin. |

The same pattern holds for its two companions:

- `feature-architecture-mental-model.md`: plugin (135 lines), template (138),
  two consumers.
- `react-feature-folder.md` (`REACT-ARCH`): plugin (232 lines), template
  (235), two consumers.

`diff` of position 1 against position 2 reports 268 changed lines in 11
hunks. `bin/validate.sh` passes with all of this in place.

## 3. The six faults

**F1. Two files define the same rules.** Positions 1 and 2 both declare
`defines: [ARCH, ARCH-APP]`. `KNOW-01` allows one. `check_rule_ids` builds the
set of defined IDs as a union of five folders (`bin/validate.sh:108`), so a
second definition is invisible to it.

**F2. The copy has drifted, and in the better direction.** The template copy
moved the tool configurations of § 13 (`bun lint` zones, Biome, Sheriff) to a
stack guide. The origin still holds them. The template's own
`foundations/README.md` says "A foundation names no tool"; the origin breaks
the rule its copy follows.

**F3. The docs disagree on which file is the copy.** `KNOW-02` reads "The
plugin's copy of a foundation is read only when the project has none".
`README.md`, "Doc layers", reads "Project foundation: a copy of each
discipline origin". Each calls the other one the copy.

**F4. The plugin's docs folder has two contradictory definitions.**
`README.md` and `plugins/tc96/README.md` call `plugins/tc96/docs/` "reference
material the skills link to". `KNOW-10` says reference material "is never
normative". That folder holds 65 files with `defines:`.

**F5. A foundation has three possible origins.** Feature Architecture, Data
Flow and Schema First start in the plugin. Testing, Accessibility,
Performance and Documentation start in `templates/base/docs/foundations/`.
Writing starts in `docs/foundations/` and is copied to the templates with a
reworded `WRITE-12`. `BUN-TEST` is defined in the plugin's `bun-test.md` and again in
the seven `bun-tests*.md` files that existed only in the template's stack
folder.

**F6. The layer model is written three times, three ways.** `KNOW` § 2 lists
eight layers, `README.md` "Doc layers" lists six, and
`templates/base/docs/README.md` lists three kinds of doc. `AGENTS.md` repeats
the README's table as prose, against `KNOW-07`.

Smaller facts that follow from the same cause:

- The provenance stamps are written by hand and are wrong: the copy says
  `origin: tc96 plugin 0.9.0`, the mental model says `0.3.0`, and
  `plugins/tc96/.claude-plugin/plugin.json` says `0.3.0`.
- The plugin's docs link to `../../referencias/` ten times in five files, six
  of them in the two Feature Architecture files; the folder is not in this
  repository. `check_links` scans only `tests/consumers/`
  (`bin/validate.sh:76`), so the plugin's links are unchecked.
- § 15 of the origin, "Skill contract", is a procedure inside a foundation,
  against the README barrier "a procedure belongs to a skill or agent".
- The file is `feature-architecture.md` in the plugin and `architecture.md`
  in a project, so a search for one name misses the other.

## 4. The design

One sentence: **a doc has one tracked position, inside the plugin, laid out
exactly as a project lays it out; everything else is produced from it.**

### 4.1 Why the plugin holds the origin

A plugin is installed from its own folder and can read nothing outside it.
Skills fall back to the plugin's docs when a project has none (`KNOW-02`), so
the docs must exist inside `plugins/tc96/`. A top-level `knowledge/` folder
would need a tracked copy inside the plugin, which is a second position. The
plugin is the only place where one position is enough.

### 4.2 Same layout on both sides

The plugin's `docs/` takes the layout a project already has:

```
plugins/tc96/docs/
├── foundations/                  # disciplines: rules and reasons, no tool named
│   ├── README.md                 # index: file, prefixes, version
│   ├── glossary.md
│   ├── feature-architecture.md   # ARCH, ARCH-APP
│   ├── feature-architecture-example.md
│   ├── feature-architecture-mental-model.md
│   ├── data-flow.md              # DF
│   ├── data-flow-monorepo.md     # DF-MONO
│   ├── data-flow-bff.md          # DF-BFF
│   ├── schema-first.md           # SCH
│   ├── testing.md                # TEST
│   ├── accessibility.md          # A11Y
│   ├── performance.md            # PERF
│   ├── documentation.md          # DOC
│   └── writing.md                # WRITE
└── stack/                        # one folder per tool: how it applies the disciplines
    ├── lint-enforcement.md
    ├── test-scope.md
    ├── bun/
    ├── react/
    ├── tanstack/
    ├── zod/
    ├── drizzle/
    └── elysia/
```

Three things follow from the shared layout:

- **A relative link is the same in the plugin and in a project.**
  `../stack/react/react-feature-folder.md` resolves in both, so a projected
  file needs no rewriting and is byte-identical to its origin.
- **A skill finds a doc with one path.** It reads `docs/<path>` in the
  project and, when the file is absent, `${CLAUDE_PLUGIN_ROOT}/docs/<path>`.
  This is `KNOW-02` as a lookup, with no table of path pairs.
- **A file has one name everywhere.** The name is the title in kebab-case.
- **A doc carries its own history.** What changed in each version is the
  "History" of the doc's "Versions" section; there is no separate changelog
  file per discipline.

### 4.3 Three positions, one of them tracked

| Position | Folder | Tracked here | Written by |
| --- | --- | --- | --- |
| Origin | `plugins/tc96/docs/` | yes | a person, in a commit |
| Projection | `docs/foundations/`, `docs/stack/` of a created project | in that project, not here | `bin/new-project.sh`, from the origin |
| Map | `templates/single/`, `monorepo/`, `capability/`, and the maps of `templates/base/docs/` | yes | a person; cites IDs, defines none |

"Copy" keeps one meaning: a projection. The template folders stop holding
foundations and stack guides at all.

### 4.4 How a project is filled

`templates/base/knowledge.txt` lists the origin paths every project receives,
one per line, relative to `plugins/tc96/docs/`:

```text
foundations/README.md
foundations/feature-architecture.md
foundations/feature-architecture-mental-model.md
stack/lint-enforcement.md
stack/react/react-feature-folder.md
```

`bin/new-project.sh` copies each listed file to `docs/<same path>` after the
template layers. The file's own frontmatter already carries `version`,
`origin: tc96-claude` and `local-changes: []`, as
`docs/foundations/knowledge-layers.md` does today, so nothing is stamped at
copy time. From the first commit the project owns its projection and changes
it through a decision record, as now.

An origin is written to read true in both places: "this repository", never
"the harness" or "this project".

### 4.5 What each kind of doc may hold

One vocabulary, replacing the three models of F6.

| Kind | Holds | Defines rule IDs | Never holds |
| --- | --- | --- | --- |
| Foundation | a discipline: concepts, rules, reasons | yes | a tool's name or configuration; a procedure |
| Stack guide | how one tool applies the disciplines; the tool's own rules | yes, for the tool's prefixes | a rule that is true without the tool |
| Map | where one project applies a rule: its apps, capabilities, commands | no | rule text; a column a foundation already has |
| Procedure | the order of steps of a task, in a skill or agent | no (the catalog case of `KNOW-01` aside) | rule text |
| Check | a hook, lint rule or script that enforces an ID | no | — |

The harness keeps one doc of its own, `docs/foundations/knowledge-layers.md`
(`KNOW`): it is about this repository's folders and has no reader in a
project. `writing.md` moves to the origin, since projects follow it too.

## 5. Feature Architecture after the change

Each section of today's 1,215-line origin goes to the kind of § 4.5 it
belongs to. Line counts are estimates from the heading positions of the
current file.

| Today | Goes to | Kind | About |
| --- | --- | --- | --- |
| §§ 1–8, 10–12, 14, 16 | `foundations/feature-architecture.md` | Foundation, `defines: [ARCH, ARCH-APP]` | 560 lines |
| § 9 "A feature, end to end", § 17 "The documented folder trees" | `foundations/feature-architecture-example.md` | Foundation, defines nothing | 320 lines |
| § 13, the tool tables and configurations | `stack/lint-enforcement.md` (the template's version becomes the origin) | Stack guide | 245 lines |
| § 13, "Adopting it" and "What a lint rule does not express" | stay in `feature-architecture.md` § 13 | Foundation | 35 lines |
| § 15 "Skill contract" | the `feature-architecture` skill, when it is written | Procedure | 40 lines |
| the mental model | `foundations/feature-architecture-mental-model.md`, unchanged | Foundation, defines nothing | 135 lines |
| the React rules | `stack/react/react-feature-folder.md` (`REACT-ARCH`), unchanged | Stack guide | 232 lines |

Positions after the change:

| Position | Before | After |
| --- | --- | --- |
| Files that define `ARCH` | 4 (origin, template, two consumers) | 1 |
| Tracked files holding the Feature Architecture text | 4 | 1 |
| File names for the same doc | 2 | 1 |
| Places that list every `ARCH` ID with its verification | 2 (§ 11, `templates/monorepo/ARCHITECTURE.md`) | 1 (§ 11) |

`templates/monorepo/ARCHITECTURE.md` keeps "Layers", "Enforcement" and
"Decisions in force". Its "Rule IDs" table becomes one line that points to
§ 11; "Enforcement" keeps a row only for a rule this project checks by
machine, with the command. `templates/single/ARCHITECTURE.md` already has
this shape.

## 6. Text to change in the harness docs

Ready to apply; each replaces the text named.

**`KNOW` § 2, rows "Knowledge" and "Tool guide":**

| Layer | Its job | Defines rules | Lives in |
| --- | --- | --- | --- |
| Foundation | The rules and reasons of one discipline | Yes | origin: `plugins/tc96/docs/foundations/`; projection: a project's `docs/foundations/` |
| Stack guide | How one tool applies the disciplines | Yes, for that tool's prefixes | origin: `plugins/tc96/docs/stack/<tool>/`; projection: a project's `docs/stack/<tool>/` |
| Map | Where one project applies a rule | No | a project's `ARCHITECTURE.md` and `docs/*.md`; here, `templates/` |

**`KNOW-02`:**

> Inside a project, the project's projection is the source of a rule. A skill
> reads `docs/<path>` in the project and reads the same path under the
> plugin's `docs/` only when the project has no such file.

**New `KNOW-12`:**

> A doc has one tracked position in this repository: its origin under
> `plugins/tc96/docs/`. A project's `docs/foundations/` and `docs/stack/` are
> projections, written by `bin/new-project.sh` from the paths listed in
> `templates/base/knowledge.txt`, byte-identical to the origin on the day
> they are written. `templates/` holds maps only. Status: enforced by
> `bin/validate.sh`.

**New `KNOW-13`:**

> The plugin's `docs/` and a project's `docs/` share one layout, so a
> relative link and a file name are the same in both. An origin links only
> to files under `plugins/tc96/docs/` or to public pages.

**`KNOW-10`:** unchanged. It now reads true, once F4's sentence is fixed.

**`README.md` and `plugins/tc96/README.md`, the `docs/` line:**

> `docs/` — the origin of every foundation and stack guide (`KNOW-12`)

**`README.md`, "Where a change goes", the last four rows become:**

| Change | Place |
| --- | --- |
| Rule on how the harness layers knowledge | `docs/foundations/knowledge-layers.md` |
| A discipline: its rules and reasons | `plugins/tc96/docs/foundations/` |
| How one tool applies the disciplines | `plugins/tc96/docs/stack/<tool>/` |
| Which docs every new project receives | `templates/base/knowledge.txt` |
| A project's own choices (capabilities, apps, names) | `templates/single/`, `monorepo/`, `capability/` |

**`README.md` "Doc layers" and `AGENTS.md` "Doc layers" and "Barriers":**
both sections are removed. `AGENTS.md` keeps one line:

> Where each kind of doc lives and what it may hold: `KNOW` §§ 2 and 3.

## 7. Checks that hold the design

`KNOW-06` says what must happen every time is a check. Four additions to
`bin/validate.sh`, each failing on a fault of § 3:

| Check | Fails when | Fault |
| --- | --- | --- |
| one definer per rule ID | two tracked files outside `tests/` define the same rule ID | F1 |
| templates hold maps only | a file under `templates/` has `defines:`, or `templates/base/docs/foundations/` or `stack/` holds a foundation or guide | F1, F5 |
| the manifest resolves | a path in `templates/base/knowledge.txt` has no file under `plugins/tc96/docs/` | F2 |
| origin links resolve | a relative link in `plugins/tc96/docs/` points to a missing file, or outside that folder | the ten `referencias` links |

`tests/smoke.sh` gains one comparison: each projected file of a freshly
installed consumer is identical to its origin (`cmp`).

## 8. Order of the change

Each step leaves `bin/validate.sh` passing and is one commit.

1. Fix the words: `KNOW` § 2, `KNOW-02`, `KNOW-12`, `KNOW-13`, the README and
   `AGENTS.md` text of § 6. No file moves.
2. Move the plugin's docs to `foundations/` and `stack/<tool>/`, and update
   the paths the four skills cite.
3. Feature Architecture, the case study: take the template's version as the
   base (it already has § 13 split out), restore what only the origin has,
   split § 9 and § 17 into the example file, add `version: 1.0.0`, replace
   the `referencias` links with cited IDs in plain text.
4. Add `templates/base/knowledge.txt` and the projection step to
   `bin/new-project.sh`; delete the Feature Architecture files from
   `templates/base/docs/`; run `tests/smoke.sh --update`.
5. Repeat steps 3 and 4 for Data Flow, Schema First and Writing, then for the
   disciplines that start in the templates (Testing, Accessibility,
   Performance, Documentation, the glossary, `BUN-TEST`).
6. Add the checks of § 7.

Steps 3 and 4 prove the design on one discipline before step 5 repeats it.

## 9. Decisions for the owner

1. **Consumer fixtures.** `tests/consumers/` would still hold two generated
   copies of every projected doc. Recommended: leave projected paths out of
   the committed consumers and let the `cmp` of § 7 cover them, so a grep for
   a rule finds one file. The cost: a consumer tree no longer shows
   everything a new project gets.
2. **The "Rule IDs" table of `templates/monorepo/ARCHITECTURE.md`**, added in
   commit `59c1fe3`. Recommended: replace it with the pointer of § 5, since
   its two columns repeat § 11. Keeping it is coherent only if
   `bin/validate.sh` generates it from § 11.
3. **§ 15 "Skill contract".** Recommended: it leaves the foundation in the
   commit that adds the `feature-architecture` skill, not before, so the
   procedure is never without a home.
4. **File name.** Recommended: `feature-architecture.md`, matching the title
   and the mental model's file. Projects created before the change keep
   `architecture.md`.

## 10. Open items outside this proposal

- `MONO-*` is cited 93 times in `plugins/` and `templates/` and defined in no
  file of this repository; its source, "Monorepo com Bun", was not brought.
- `plugins/tc96/docs/boards/` and `design-docs/` fit none of the kinds of
  § 4.5.
- The plugin has no `LICENSE`, and `.DS_Store` files sit in its folder
  (output of `claude plugin validate`, run by `bin/validate.sh`).
