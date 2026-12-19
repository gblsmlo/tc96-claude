# Layout

Where the planning documents live in a tc96 project, how they are named
and how the work is reported.

## 1. Find the project shape and `<specs>`

`<specs>` is the folder that holds the epics. The first yes wins.

| Row | Question | Shape and `<specs>` |
| --- | --- | --- |
| 1 | Does `docs/capabilities/` exist? | Monorepo. `<specs>` is `specs/<c>`, at the repository root, where `<c>` is the owner capability of § 2. |
| 2 | Does `docs/product-specs/` exist, or `docs/index.md` with no `workspaces` in the root `package.json` and no `pnpm-workspace.yaml`? | Single app. `<specs>` is `docs/product-specs`. Create the folder when it is missing, and its `index.md`, holding only the heading `# Product specs`, when that is missing. |
| 3 | Otherwise | The project has no tc96 docs tree. Ask the person: "Run `tc96-claude docs` first (`tc96-claude docs --monorepo` for a project with workspaces), or do I create only the specs folder?" On "create", use the path of row 1 when the root `package.json` has `workspaces` or a `pnpm-workspace.yaml` exists, otherwise the path of row 2. |

## 2. Capabilities

A capability is a permanent area of the business; an epic is delivered
inside one owner capability and may reach others.

1. List the areas the briefing gives rules about, whatever it calls
   them. `invite colleagues, up to the seats of the plan` names two:
   who belongs to a workspace, and what a plan allows.
2. Find the key of each area; the first yes wins.

   | Row | Question | Key |
   | --- | --- | --- |
   | 1 | Does `docs/capabilities/<key>/` exist for this area? | that key |
   | 2 | Is the area in the platform catalog, [capabilities.md](../../../docs/boards/capabilities.md) § Platform catalog? | that key |
   | 3 | Does `packages/core/<key>` exist for this area? | that key |
   | 4 | None | Ask the person for the key, and write `given by the person` beside it in `## Capabilities`. Never create one. |

3. The owner is the one capability whose rules or contract the epic
   changes. A capability the epic only reads from, or calls, is
   `reached`. In the example, `tenancy` is the owner and `billing` is
   reached. When two could own it, the owner is the one that holds the
   entity the epic creates or changes: an invite belongs to `tenancy`,
   even when the briefing says who may send it. When the code names the
   area differently from the key found (`packages/core/workspaces` for
   `tenancy`), keep the key and name the difference in the report. An
   area the product does not have (a plan, in a product with no
   billing) is not a capability of the epic: its rule becomes a
   requirement of the owner.

## 3. Tree

`<epic>` is the folder of one epic, `<specs>/<slug>`.

```
<specs>/team-invites/
  briefing.md          the input, word for word
  epic.md              the brief
  design.md  data-model.md  schema.md  rls-policies.md  migration.md
  stories/
    S-1-send-an-invite/
      spec.md
      tasks.md
docs/design-docs/constitution.md
```

- rules.md § 4 says which of the five documents of the third line an
  epic gets.
- A `_template.md` the project keeps in `<specs>` is left as it is: an
  epic's documents come from this skill's `templates/`.
- The epic's folder is the `<slug>` of its title. A story folder is the
  story's ID, a `-`, and the `<slug>` of its title.
- `<slug>` is made from a title: keep its first five words, write
  them in lower case, remove accents, and turn every run of characters
  other than `a-z` and `0-9` into one `-`.
  `Convite por e-mail público` gives `convite-por-e-mail-publico`.

## 4. IDs

| Thing | ID | Numbered within |
| --- | --- | --- |
| Requirement | `R-<n>` | the epic |
| Decision | `D-<n>` | the epic, across all its documents |
| Story | `S-<n>` | the epic |
| Acceptance criterion | `AC-<n>` | the story |
| Task | `T-<n>` | the story |
| Base task | `B-<n>` | the epic |
| Constitution rule | `C-<n>` | the project |

- The next number is the highest in use plus one; with none, 1.
- The ID of a requirement, a decision or a story is never reused or
  renumbered: what is given up keeps its row and gets a status of § 5.
  Criteria and tasks have no status: they are renumbered freely until
  the story is `planned`; after that, a removed one leaves a gap.
- Several IDs in one cell or on one line are separated by `, `. With
  none, write `—`.

## 5. Statuses

The status is the line `Status: <value>` under the title; in `epic.md`
the capability follows it on the same line, after ` · `. The values are
written in English. `draft` and `dropped` are added to the three spec
statuses of the project's docs (`planned`, `active`, `shipped`).

| Thing | Values | Set |
| --- | --- | --- |
| Epic (`epic.md`) and each of its five documents | `draft`, `planned`, `active`, `shipped`, `dropped` | `draft` when written; `planned` at SKILL.md step 10; the rest by the person |
| Requirement | `proposed`, `accepted`, `declined` | as rules.md § 2 and § 10 say |
| Decision | `proposed`, `accepted`, `superseded by D-<m>`, `dropped` | as rules.md § 9 and § 10 say |
| Story (`spec.md`) | `draft`, `planned`, `active`, `shipped`, `dropped` | `draft` when written; `planned` at SKILL.md step 9; the rest by the person |

`planned` is the approved plan: ready for execution, with nothing left
for the planning to do. A story gets it only when its gate B passed, it
has no open question and every decision it cites is `accepted`; an epic
only when gate C passed. A gate row that failed, was not checked or waits
for the person keeps the thing `draft`, and the report names it as not
ready. A `planned` story is never handed off with an open gate.

## 6. Indexes

Written when the epic becomes `planned` (SKILL.md step 10): a `draft`
epic has no row. Add the epic's row to each index, or update it when it
is there. Follow the columns the table already has. A file or a table
that does not exist is skipped and named in the report.

| Shape | File | Add |
| --- | --- | --- |
| Monorepo | `docs/capabilities/<c>/<c>.md`, table `## Features` | one row: the outcome in one line, a link to `../../../specs/<c>/<slug>/epic.md`, the status |
| Monorepo | `docs/capabilities/index.md`, table `## Edges between capabilities` | one row per capability the epic reaches, when the pair is not there yet: the epic's owner as `Consumer`, the reached one as `Owner`. `Through` and `What` come from the decision of `design.md` that holds the contract. `Consumers of the owner` is the number of rows of the table with that `Owner`, this one included, written in every one of them. A reached capability with no row in the first table is named in the report. |
| Single app | `docs/product-specs/index.md` | one line: the title, a link to `<slug>/epic.md`, the status |
| Both | `docs/design-docs/index.md` | one line for `constitution.md`, when this run created it |

## 7. Writing conventions

- Headings, IDs, status values and the names of table columns stay in
  English: `check_specs.py` reads them.
- The prose is written in the language of the documents already under
  `docs/`. With none, or with more than one, in the language the person writes in. The titles
  of the epic and of its stories are in that same language: a title
  given in another one is translated.
- Every line of a template that holds text in angle brackets is filled
  or deleted. Any other text in angle brackets is written in backticks.
  An example row of a table is replaced by real rows.
- A section with nothing to say holds the one line `None.`, never a
  bullet.
- A date is written `YYYY-MM-DD`.

## 8. The report

Give these parts, in this order. Leave out a part that has nothing.

1. **Epic**: title, `<epic>` path, owner capability, capabilities reached.
2. **Documents**: each file written or changed, and each of the five
   documents not written with its reason.
3. **Requirements**: how many are `market` and how many `own`; each one
   still `proposed`.
4. **Stories**: ID, title, status, the `Model:` line of its `tasks.md`.
   Then the base tasks and the waves of `## Build waves`, one line each.
   For each `draft`, the gate row that failed, or the requirement or
   decision it waits for. Each story split or added after the yes.
5. **Gates**: per gate, the rounds run, the last verdict line and the
   judge (`independent` or `self`).
6. **Check**: the last line of the writer's last run of `check_specs.py`.
   When the script did not run, say so and why.
7. **Defaults picked**: each one from row 3 of the table in SKILL.md
   step 2, and the proof of the outcome when it was proposed, in one
   line each.
8. **Open questions**: each with its owner.
9. **Waiting for your yes**: each text of rules.md § 10 that applies now.
