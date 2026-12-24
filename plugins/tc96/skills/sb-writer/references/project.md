---
description: "The project facts read before any story is written, reviewed or run: paths, setup, notes, gates and the report."
---

# The project: read it before anything else

Every request starts here. Do the sections in order and keep the answers:
SKILL.md and the other references use them by name.

## 1. Paths

- `<scripts>` is the absolute path of the `scripts/` folder beside
  SKILL.md. Commands run from the Storybook workspace (section 3), never
  from the skill's folder. The scripts need Node 22 or later and read CSF 3 and
  CSF 4 with the project's own Storybook parser.
- `<repository>` is the main checkout's folder name:
  `basename "$(dirname "$(git rev-parse --path-format=absolute --git-common-dir)")"`.
- `<tmp>` is `<OS temp folder>/<repository>-storybook/`
  (`/tmp/acme-ui-storybook/`), created on first use, outside the project.
  Backups and run outputs go there. Never the session's scratch folder: it
  can be cleared when the session restarts, and the backups must outlive it.
- Every `npx` in these files is written with the project's package runner:
  `bunx` with a `bun.lock`, `pnpm exec` with a `pnpm-lock.yaml`, else `npx`.

## 2. The request

| The request… | It is | Allowed |
| --- | --- | --- |
| asks why, what, where or whether, and reading answers it ("where does this story go?", "why is it not in the sidebar?") | a question | read and list; no file written, no test run |
| asks to run tests or prove a play, also as a question only a run answers ("why does this story fail?") | a run | the tests and the flip proof; no fix applied, no file left changed |
| asks to review, audit or check existing stories, and not to fix them | a review | read and list; no file written, no test run |
| asks to write, adjust, split, fix or migrate | a change | what the steps of SKILL.md or review.md say |

## 3. The Storybook workspace

```sh
find . -name 'main.*' -path '*/.storybook/*' -not -path '*/node_modules/*'
```

| Found | Do |
| --- | --- |
| one | It is the configuration. The Storybook workspace is the folder that holds `.storybook`. |
| several | Take the one whose `stories` globs match the component's story files; for a component with none, the one in the component's package. A request that names no component (a migration, a search) uses every one and names each in the report. |
| none | Storybook is not set up. A question about a component is still answered from its source. Anything else: stop and report `npx storybook@latest init`. Run it only when the person says so, then do section 8. |

## 4. The facts

Read each once and write it down.

| Fact | Read it in | When it is missing or different |
| --- | --- | --- |
| Storybook version | `node_modules/storybook/package.json` | These files are written for 11. Confirm an import or a command in the installed version before using it. |
| Install | each workspace package the stories import has its folder in `node_modules` (`node_modules/@acme/ui`) | Missing or older than the lockfile: run the project's install from its lockfile (`bun install --frozen-lockfile`, `pnpm install --frozen-lockfile`, `npm ci`) before any run or docs command. It changes no tracked file. |
| Story globs | `stories` in `main.*`, relative to `.storybook` | — |
| Story location | where the existing story files are | Beside the component's source, or in a stories tree: architecture.md § One folder per component. |
| Format | the default export of `preview.*` (table below) | — |
| Vitest addon | `@storybook/addon-vitest` in `addons` | No story runs as a test: write the files, run nothing, list every `play` under "Not verified by the tests". Note 3. |
| Theme projects | the Vitest config: each project whose plugins include `storybookTest` | One project with the theme as a toolbar global: only the default theme is tested; say which. |
| Accessibility level | `parameters.a11y.test` in `preview.*` | Not `'error'`, or `@storybook/addon-a11y` missing: a green run does not cover accessibility. Note 4. |
| Accessibility tags | `parameters.a11y.options.runOnly` in `preview.*` | Missing, or without `wcag22aa`: axe skips the WCAG 2.2 rules, `target-size` among them (`A11Y-10`). Note 4. |
| Pseudo-states addon | `storybook-addon-pseudo-states` in `addons` | Hover, focus and active looks are not delivered. Note 5. |
| Sidebar order | `storySorts` in `main.*`, or `parameters.options.storySort` in `preview.*` | Anything but the five groups in order: note 6. |
| Preview tags | `tags` in `preview.*` | They remove `dev`: note 7. |
| Project tags | `tags` in `main.*` | `needs-work` not declared when a file gets it: note 11. |

**The format**

| The preview's default export | Format | Write |
| --- | --- | --- |
| `definePreview({...})` | CSF 4 | CSF 4 |
| a plain object or a `Preview`-typed object; or no preview file | CSF 3 | CSF 3. Every file written or changed is listed as pending migration. Note 2. |
| `definePreview`, while story files are still CSF 3 | CSF 4, half migrated | A new file in CSF 4. A file adjusted or split keeps its format and is listed for the codemod. |
| any, while the story files are functions with `.args` or `.story` | CSF 2 | Stop and report `npx storybook migrate csf-2-to-3 --glob="<stories glob>"`. A question is still answered, reading the files as written. |

One file never mixes two formats. The syntax of each is in csf.md.

## 5. Project documents and other sessions

- `AGENTS.md`, a guide, an `.mdx` page and the habits of neighbour files
  say where things are and which commands run. The story rules are these
  references.
- A document that forbids what these references ask (one stories file per
  component, `!dev` on test stories): follow the references and quote the
  document (`file:line`) in the report. Only a request that itself says to
  keep the project's rule changes this; then list what was left out under
  "Not adjusted" or "Not delivered".
- A document and the code disagree: go by the code and report it.
- Never edited without the person's yes: the component, `main.*`,
  `preview.*`, the test config, a gate, a helper another folder imports.
  Each is reported.
- One writer per Storybook workspace: a story file that does not compile
  fails the run of every folder. Uncommitted changes in other folders are
  not yours. A run that fails on a file outside your folder: quote the
  error and stop.

## 6. Story gates (before the first edit of a change)

A story gate is a check the project runs on every change (a CI step, or a
script its `check`, `lint`, `ci` or `validate` script calls) whose source
reads story or docs files.

1. Find them: `grep -ln "stories\|\.mdx"` over the CI workflow files and
   the files those scripts call, then read each match; a script that only skips story files is not one.
2. Run each once and keep the output in `<tmp>/gates-before.txt`.
3. After the change, run each again and compare line by line. A line in
   both is "already failing before this change". A new line is "fails
   because of this change; the project changes the gate". Quote both in
   the report. Neither is a reason to write the files another way.

## 7. Project notes (the first lines of a report)

What the project has to decide. Give each note that applies, in this
order, with its text.

1. Storybook not set up: the init command.
2. CSF 3: "Migrate to CSF 4 as a change of its own" with the steps of
   csf.md § Migrating to CSF 4, and the files left pending migration.
3. Vitest addon missing: no story test ran;
   `npx storybook add @storybook/addon-vitest`.
4. Accessibility not an error, or without the WCAG 2.2 tags (`A11Y-10`,
   `A11Y-16`), in the preview:
   `parameters: { a11y: { test: 'error', options: { runOnly: ['wcag2a', 'wcag2aa', 'wcag21a', 'wcag21aa', 'wcag22aa', 'best-practice'] } } }`.
5. Pseudo-states addon missing:
   `npx storybook add storybook-addon-pseudo-states@<storybook version>`,
   the same version as `storybook`
   (`npm view storybook-addon-pseudo-states@<version> peerDependencies`
   shows `storybook: ^<version>`). On CSF 4 it is also a call in
   `definePreview({ addons: [...] })`.
6. Sidebar order: no comparator: the snippet of architecture.md § Sidebar
   order. A list of groups that differs: its `file:line` and the five
   names. A comparator of another shape: its lines, the order they give
   today and the wanted order.
7. Preview tags remove `dev`: `file:line`.
8. A story gate that rejects the group files, or that this change turned
   red: its output.
9. A project document that forbids what the references ask: `file:line`.
10. Storybook's own `write-stories`, `test-stories` or `component-docs`
    skill in `.claude/skills/` or `.agents/skills/`: it answers the same
    requests with other rules; recommend removing it.
11. `needs-work` set on a file while `main.*` does not declare it:
    `tags: { 'needs-work': {} }`.
12. A layer the skill had to derive (architecture.md § Titles and ids).

## 8. Setting Storybook up from zero (only on the person's yes)

1. `npx storybook@latest init`, in the package that will hold Storybook.
2. Delete the example stories it adds: they are no precedent.
3. Add the Vitest addon (note 3) and set accessibility as an error
   (note 4).
4. Add the sidebar order (note 6). Steps 3 and 4 edit `main` and
   `preview`: the person's yes to the setup covers them.
5. Offer the pseudo-states addon (note 5).
6. Read section 4 again: the format is whatever `init` wrote.

## 9. The report

One report per request, in the language of the request. Sections in this
order; a section with nothing in it is left out.

"Written by" names the kind of request: write, review, adjust or test.

| Section | Holds | Written by |
| --- | --- | --- |
| (first lines) | the project notes that apply | all |
| Result | the command, the folder it ran from, what the filter selected, and the per-theme table of tests.md § 8 | write, adjust, test |
| Stories written | `File`, `Story`, `Group`, `Request item it answers` | write |
| Divergences | the table of review.md § 3 | review |
| Before and after | story files, stories per group and tests per theme, before and after; `Old id`, `New id`, `Change`, `Row`; references updated (`file:line`); the backup path | adjust |
| Failures | each failing story: kind, output quoted, suggested fix with `file:line`, applied or not | write, adjust, test |
| Flip proof | the table `flip-plays.mjs` prints | write, adjust, test |
| Weak plays | each with the assertion that would prove it; how many plays were read | review, test |
| Not delivered | request items with no story, and what each needs; each contract test owed (the prop and what to check); each refused story and the question that refused it | write, adjust |
| Not adjusted | divergences left as found, and why | adjust |
| Not verified by the tests | tests.md § 7 | write, adjust, test |
| Component suggestions | `Kind (bug, accessibility, API)`, `File:line`, `Suggestion` | all |
| Project documents that contradict the code | `file:line` and what the code does | all |
