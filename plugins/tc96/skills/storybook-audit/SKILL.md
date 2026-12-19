---
name: storybook-audit
description: Checks existing stories against the story rules, adjusts what diverges (never the component), updates ids and references, runs the tests and reports before and after. Migrates to CSF 4 on request.
tags:
  - skill
  - storybook
  - frontend
---

# storybook-audit

Check the existing stories of a component against the story rules, adjust
them, and report before and after. A story that diverges is adjusted, not
only reported; the component is never changed.

## References

The rules are in `../storybook-stories/references/`, shared with the
other storybook skills. This skill holds no story rule of its own: the
table of § 3 says what to look for, and its last column names the file
that decides. Read each file whole before judging against it.

| File | Holds |
| --- | --- |
| `project.md` | the project's facts, the notes and the report |
| `architecture.md` | folder, files, titles, fixtures, tags |
| `decision-matrix.md` | which story, in which group, under which name |
| `story-rules.md` | how one story is written |
| `plays.md` | how a `play` is written, and when it is weak |
| `csf.md` | the syntax, and the migration to CSF 4 |

## When this skill stops or hands over

| Case | Do |
| --- | --- |
| A question ("why are these not in the sidebar?", "review this stories file") | Do `project.md` §§ 1-5, read the files, name the rows of § 3 the stories hit, change nothing, and offer the audit. |
| A request to run tests or prove a play | `storybook-test`. |
| A request to migrate to CSF 4 | § 8 only. |
| No Storybook, or CSF 2 | Stop as project.md § 3 and § 4 say. |
| The component has no stories | Nothing to audit: say so. Writing them is `storybook-stories`. |
| A folder of several components | One component at a time, §§ 2-7 for each. |

## 1. Before the first edit (once per project)

1. Do `project.md` §§ 1-6. Its § 6 keeps the story gates' output.
2. A component is a folder with a root story file. Where stories sit
   beside the source or in a flat folder, a component's stories are the
   story files that import it.

## 2. Baseline (per component, before its first edit)

| Step | Do |
| --- | --- |
| Backup | Copy the component's story folder to `<tmp>/<title in kebab case>-backup/` (`<tmp>` as project.md § 1 says); when it exists, append `-<UTC timestamp>`. Beside the source, copy the story and helper files only. |
| Ids before | `node <scripts>/list-stories.mjs --preview-tags <the preview's tags> <folder or files> > <backup>/ids-before.txt` |
| Tests before | `storybook-test` §§ 1-4 on the folder; keep the counts per theme. A story that already fails is listed with its suggested fix; nothing is fixed here. |

- A file with no `title` prints `(no title)--…`: take its ids from
  `npx storybook tools docs list --withStoryIds`.
- Without the Vitest addon, keep the backup and the ids.

## 3. Divergences

Read every story, fixtures and helper file of the folder. Check each
story against every row; one story can hit several. Write
`| Story id | Row | Adjustment |` before editing.

| # | Found | Adjust to | Decided by |
| --- | --- | --- | --- |
| 1 | All stories in one file, or a story outside its group's file | Group files; the root file keeps `Default` | architecture |
| 2 | No `Default` | The story that renders the component as most callers use it (`Primary`, `Basic`) becomes `Default`; with none, write it | decision-matrix § 1 |
| 3 | A `Playground`, or a story that only sets `render`, `as` or `asChild` | Removed | decision-matrix § 4 |
| 4 | A `title` missing, inferred or not unique | Written | architecture |
| 5 | A second public component titled under the first | Its own folder and title beside it; every id changes | architecture |
| 6 | A helper file under another name (`<x>-layouts.tsx`, `<x>-frame.tsx`) | Merged into `<component>-fixtures`. An export nothing imports is dropped; a file another folder imports stays. Both named in the report | architecture |
| 7 | A fixtures args object with `fn()`, or a `render` function imported from the fixtures | Literal args spread in each meta, callbacks as `fn()` in each meta, `render` inline | architecture |
| 8 | `!dev` on a meta or a story | Removed | architecture |
| 9 | The root file without `autodocs`, a group file without `!autodocs` | Set | architecture |
| 10 | A project tag `main.*` does not declare | Removed, and named in the report | architecture |
| 11 | A side-by-side story (`All`, or one named after its group: `Variants`, `Sizes`) without `!test` and `!manifest`, or not first | Renamed `All`, tags added, moved first in its group file; each value it shows gets its own story (row 28) | architecture, decision-matrix § 4 |
| 12 | A story in the wrong group | Moved and renamed | decision-matrix §§ 1-2 |
| 13 | A story that differs from `Default` by two things | Split or moved | decision-matrix § 3 |
| 14 | A name after a prop (`DefaultOpen`, `ScrollFadeOff`), the component, a number, `Test`, `Demo`, a purpose | Renamed | decision-matrix § 5 |
| 15 | A Behaviors name after a prop or a step (`Controlled`, `ClickTest`), or one that promises more than its proof | A sentence that matches the proof | decision-matrix § 5, plays |
| 16 | A story whose difference is a mark or state only the story draws | Removed; a component suggestion | decision-matrix § 4 |
| 17 | An arg, parameter or decorator that repeats the preview; a meta arg repeated on a story; an arg equal to the default | Removed | story-rules |
| 18 | A state or look faked with a class or a style | The real prop or attribute; with none, row 16 | story-rules |
| 19 | A form control with no label, an error not linked to its field, two instances sharing an `id` | Label, `aria-describedby`, ids | story-rules |
| 20 | A Layouts, Variants or States story with no description, or one in `parameters.docs.description.story` | A one-line JSDoc above the export | story-rules |
| 21 | A `play` outside Behaviors | The story loses it. When it proves a guarantee, a Behaviors story with a sentence name renders the same args and takes it | decision-matrix § 1 |
| 22 | A `play` that proves several guarantees | One Behaviors story per guarantee; steps that prepare one guarantee stay together; `step` dropped | plays |
| 23 | A query by `data-slot`, a class or a test id where a role and a name exist | By role and name | plays |
| 24 | An assertion on a class, a color, a shadow or a computed style | What a user notices, or removed. For a hover or focus look: row 28 writes the `pseudo` States story and the assertion goes; without the pseudo-states addon its `play` stays as found, under "Not adjusted", while the other rows still apply to the story (file, name, tags) | plays, decision-matrix § 2 |
| 25 | An attribute assertion that mirrors an arg, other than the mirrors plays.md § The rules of a play allows | Removed. A story left with nothing to prove is removed and its look becomes a States story of the part | plays |
| 26 | A measure read while something moves | Waited for | plays |
| 27 | A module-level `fn()` the play asserts | A story-only arg | plays, csf |
| 28 | A prop value or a state the component ships with no story | Written with `storybook-stories` steps 2, 4 and 5. A guarantee with no Behaviors story is listed under "Not adjusted" for `storybook-stories` | decision-matrix § 2 |
| 29 | An `.mdx` page attached to the component | Kept, and listed in the report | — |

- A divergence from one of the files that is not in this table is
  adjusted the same way, with the file named. Anything the files do not
  decide is reported, not adjusted.

## 4. Adjust

In this order, so each step works on files already in place.

1. Files and titles: rows 1, 2, 4, 5.
2. Fixtures: rows 6, 7.
3. Groups and names: rows 3, 12-16.
4. Plays: rows 21-27.
5. Args, accessibility, descriptions and tags: rows 8-11, 17-20, 29.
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
| Tests | `storybook-test` §§ 1-4 on the folder, in every theme | Every story passes, or fails as it did in the baseline. A file left with a failing story gets `needs-work`. |
| Flip proof | `storybook-test` § 5 for every `play` written or changed | Every play is `proved`. |
| Format, lint, types | The Format and Types rows of `storybook-stories` step 7 | Clean for the folder. |
| Sidebar | The Sidebar row of `storybook-stories` step 7 | As that row says, counting every story of the ids after. |
| Manifest | `npx storybook tools docs list`, when the command runs | The root entry and one entry per group file are listed. |
| Story gates | `project.md` § 6 step 3 | Each line classified. |

Without the Vitest addon the Tests and Flip proof rows do not run.

## 7. Report

As `project.md` § 9 says.

## 8. Migrating to CSF 4 (only on request)

A change of its own: no row of § 3 is adjusted in it.

1. § 1, then a baseline as § 2 over every story folder of each
   configuration, in `<tmp>/csf4-migration-backup/`. The
   backup also copies each `.storybook` folder. With several
   configurations, one `ids-before-<the workspace's folder name>.txt` each.
2. `csf.md` § Migrating to CSF 4, steps 1-3. Outside the setup of `project.md`
   § 8, this is the only place a skill edits `main` and `preview`. A project already on CSF 4 with story
   files still in CSF 3 starts at its step 2.
3. § 6 over each configuration. The migration changes no id: compare ids
   after with ids before and list any that changed. Flip proof only for a
   `play` edited by hand after the codemod.
4. Report as § 7, with the files migrated in place of the id map.
