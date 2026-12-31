---
description: How existing stories are reviewed against the story rules, how the divergences are adjusted when asked, and how a configuration migrates to CSF 4.
---

# Review: checking the stories that exist

How the stories a component already has are checked, and adjusted when the
request asks for it. This file holds no story rule of its own: the table of
§ 3 says what to look for, and its last column names the file that decides.

## Contents

1. Before the first story is read
2. Baseline
3. Divergences
4. Adjust
5. Ids and references
6. Verify
7. Report
8. Migrating to CSF 4

| Request | Sections |
| --- | --- |
| A review ("review these stories", "what is wrong here?") | §§ 1, 3 and 7. No file changes and no test runs. |
| An adjustment ("fix", "adjust", "split", "bring these up to the rules") | §§ 1-7 |
| A migration to CSF 4 | § 8 only |

## 1. Before the first story is read

1. Do project.md §§ 1-5; for an adjustment or a migration also its § 6,
   which keeps the story gates' output.
2. A component is a folder with a root story file. Where stories sit
   beside the source or in a flat folder, a component's stories are the
   story files that import it.

## 2. Baseline (an adjustment only, per component, before its first edit)

| Step | Do |
| --- | --- |
| Backup | Copy the component's story folder to `<tmp>/<title in kebab case>-backup/` (`<tmp>` as project.md § 1 says); when it exists, append `-<UTC timestamp>`. Beside the source, copy the story and helper files only. |
| Ids before | `node <scripts>/list-stories.mjs --preview-tags <the preview's tags> <folder or files> > <backup>/ids-before.txt` |
| Tests before | tests.md §§ 1-4 on the folder; keep the counts per theme. A story that already fails is listed with its suggested fix; nothing is fixed here. |

- A file with no `title` prints `(no title)--…`: take its ids from
  `npx storybook tools docs list --withStoryIds`.
- Without the Vitest addon, keep the backup and the ids.

## 3. Divergences

Read every story, fixtures and helper file of the folder. Check each
story against every row; one story can hit several. The last column names
the file that decides: read it whole before judging against it. Write
`| Story id | File:line | Row | Adjustment |`.

A review ends here: go to § 7. An adjustment goes on with § 4.

| # | Found | Adjust to | Decided by |
| --- | --- | --- | --- |
| 1 | All stories in one file, or a story outside its group's file | Group files; the root file keeps `Default` | architecture |
| 2 | No `Default` | The story that renders the component as most callers use it (`Primary`, `Basic`) becomes `Default`; with none, write it | decision-matrix § 1 |
| 3 | A `Playground`, or a story that only sets `render`, `as` or `asChild` | Removed | decision-matrix § 4 |
| 4 | A `title` missing, inferred or not unique | Written | architecture |
| 5 | A second public component titled under the first | Its own folder and title beside it; every id changes | architecture |
| 6 | A helper file under another name (`<x>-layouts.tsx`, `<x>-frame.tsx`) | Split by what it holds: data to `<component>-fixtures`, a component a visible story renders into that story, one only a play or a measure renders to `<component>-harness`. An export nothing imports is dropped; a file another folder imports stays. Both named in the report | architecture |
| 7 | An args object of the fixtures spread in a meta, or a `render` function imported from a helper file | Each prop named in each meta, callbacks as `fn()`, `render` inline | architecture, story-rules |
| 8 | `!dev` on a group file or a story; a measures file without its three tags | Removed; set | architecture |
| 9 | The root file without `autodocs`, a group file without `!autodocs` | Set | architecture |
| 10 | A project tag `main.*` does not declare | Removed, and named in the report | architecture |
| 11 | A side-by-side story (`All`, or one named after its group: `Variants`, `Sizes`) without `!test` and `!manifest`, or not first | Renamed `All`, tags added, moved first in its group file; each value it shows gets its own story (row 28) | architecture, decision-matrix § 4 |
| 12 | A story in the wrong group, by the first question of § 2 that decides. The question and its evidence (`file:line`, or the measured boxes) are written in the row | Moved and renamed; removed when no question says yes | decision-matrix §§ 2, 4, 7, 8 |
| 13 | A story that differs from `Default` by two things, other than a Layout that passes row 30 | Split or moved | decision-matrix § 3 |
| 14 | A name after a prop (`DefaultOpen`, `ScrollFadeOff`), the component, a number, `Test`, `Demo`, a purpose | Renamed | decision-matrix § 5 |
| 15 | A Behaviors name after a prop or a step (`Controlled`, `ClickTest`), or one that promises more than its proof | A sentence that matches the proof | decision-matrix § 5, plays |
| 16 | A story whose difference is drawn by the story, or by another component | Removed; a component suggestion | decision-matrix § 4 |
| 17 | An arg, parameter or decorator that repeats the preview; a meta arg repeated on a story; an arg equal to the default | Removed | story-rules |
| 18 | A state or look faked with a class or a style | The real prop or attribute; with none, row 16 | story-rules |
| 19 | A form control with no label, an error not linked to its field, two instances sharing an `id` | Label, `aria-describedby`, ids | story-rules |
| 20 | A Compositions, Layouts, Variants or States story with no description, or one in `parameters.docs.description.story` | A one-line JSDoc above the export | story-rules |
| 21 | A `play` outside Behaviors and Measures | The story loses it. When it proves a guarantee, a Behaviors story with a sentence name renders the same args and takes it | decision-matrix § 1 |
| 22 | A `play` with unrelated events, or two stories with the same args and the same event | One Behaviors story per flow; `step` dropped | plays |
| 23 | A query by `data-slot`, a class or a test id where a role and a name exist | By role and name | plays |
| 24 | An assertion on a class, a color, a shadow or a computed style | What a user notices, or removed. For a hover or focus look: row 28 writes the `pseudo` States story and the assertion goes; without the pseudo-states addon its `play` stays as found, under "Not adjusted", while the other rows still apply to the story (file, name, tags) | plays, decision-matrix § 2 |
| 25 | An attribute assertion that mirrors an arg, other than the mirrors plays.md § The rules of a play allows | Removed. A story left with nothing to prove is removed and its look becomes a States story of the part | plays |
| 26 | A measure read while something moves | Waited for | plays |
| 27 | A module-level `fn()` the play asserts | A story-only arg of the Behaviors file | plays, csf |
| 28 | A value, a state or a placement that §§ 2, 7 and 8 give a story and that has none | Written with steps 2, 4 and 5 of SKILL.md § Write. A guarantee with no Behaviors story is listed under "Not adjusted", for a write request | decision-matrix § 2 |
| 29 | An `.mdx` page attached to the component | Kept, and listed in the report | — |
| 30 | A Layouts story that fails a check of the placement test | Removed, with the check that refused it. The report names the story that still renders that case, or says none does: a removed story takes its accessibility check with it | decision-matrix § 7 |
| 31 | A `Default` that does not show its main content | It takes the content; the story that only added that content goes | decision-matrix § 1 |
| 32 | A States story whose name is not in the list, or that repeats a state with other content | Renamed to the listed state it is; removed when it is none | decision-matrix § 8 |
| 33 | A Behaviors story with no user event | A measure moves to the measures file; a role, a name or a presence is removed only once a contract test covers it, and is listed as owed until then | architecture, plays |
| 34 | A Compositions story whose body is made of another component, or repeats the part `Default` has | Removed, with the check that refused it. A Layouts or a Usages story that passes the three checks moves here | decision-matrix § 7 |
| 35 | A story outside Behaviors and Measures that renders a component imported from a helper file (`<FilterableFeed />` from the fixtures), or that imports the harness | The markup and its state written in the story. A copy that only a play still needs goes to the harness | architecture, story-rules |
| 36 | An arg only the story understands (`showFooter`) in a story a reader sees | Removed: the part's look goes in the `render`; a part that comes and goes is no story (row 12) | story-rules, decision-matrix § 4 |
| 37 | A control that changes nothing, or one that edits data, a node, a callback or the state the `render` keeps | `controls.include` on the meta; `controls: { disable: true }` on a story whose `render` takes no args | story-rules |

- Every story outside `Default` is judged, not only the suspicious ones:
  `| Story | Question that decides | Evidence | Group | Keep, move or remove |`,
  beside the divergences. A row with no evidence is not judged.
- A divergence from one of the files that is not in this table is
  adjusted the same way, with the file named. Anything the files do not
  decide is reported, not adjusted.

## 4. Adjust (only when the request asks for the change)

A story that diverges is adjusted, not only reported; the component is
never changed. In this order, so each step works on files already in place.

1. Files and titles: rows 1, 2, 4, 5.
2. Fixtures and render: rows 6, 7, 35.
3. Groups and names: rows 3, 12-16, 30-33.
4. Plays: rows 21-27.
5. Args, accessibility, descriptions and tags: rows 8-11, 17-20, 29, 36, 37.
6. Missing stories: row 28.

## 5. Ids and references

1. `list-stories.mjs` again, to `<backup>/ids-after.txt`. Write the map of
   every story that moved, was renamed, split or removed:
   `| Old id | New id (or "removed") | Change | Row |`.
2. For every old id and old export name, search the repository:
   `grep -rn "<old id>" . --exclude-dir=node_modules`, and the imports of
   the moved files. Update each hit (docs, `.mdx` pages, other stories,
   test scopes) and list it as `file:line`.

## 6. Verify

| Check | How | Passes when |
| --- | --- | --- |
| Tests | tests.md §§ 1-4 on the folder, in every theme | Every story passes, or fails as it did in the baseline. A file left with a failing story gets `needs-work`. |
| Flip proof | tests.md § 5 for every `play` written or changed | Every play is `proved`. |
| Format, lint, types | The Format and Types rows of SKILL.md § Write, step 7 | Clean for the folder. |
| Sidebar | The Sidebar row of SKILL.md § Write, step 7 | As that row says, counting every story of the ids after. |
| Manifest | `npx storybook tools docs list`, when the command runs | The root entry and one entry per group file are listed. |
| Story gates | project.md § 6 step 3 | Each line classified. |

Without the Vitest addon the Tests and Flip proof rows do not run.

## 7. Report

As project.md § 9 says.

- A review reports the Divergences table of § 3 ordered by what it costs
  the reader: a story that proves less than its name says, then a missing
  story, then groups, names and files. It adds the weak plays of tests.md
  § 6 and says which files and how many plays were read. With no
  divergence it says so. It ends by offering the adjustment.
- An adjustment reports before and after.

## 8. Migrating to CSF 4 (only on request)

A change of its own: no row of § 3 is adjusted in it.

1. § 1, then a baseline as § 2 over every story folder of each
   configuration, in `<tmp>/csf4-migration-backup/`. The
   backup also copies each `.storybook` folder. With several
   configurations, one `ids-before-<the workspace's folder name>.txt` each.
2. csf.md § Migrating to CSF 4, steps 1-3. Outside the setup of project.md
   § 8, this is the only place a change edits `main` and `preview`. A project already on CSF 4 with story
   files still in CSF 3 starts at its step 2.
3. § 6 over each configuration. The migration changes no id: compare ids
   after with ids before and list any that changed. Flip proof only for a
   `play` edited by hand after the codemod.
4. Report as § 7, with the files migrated in place of the id map.
