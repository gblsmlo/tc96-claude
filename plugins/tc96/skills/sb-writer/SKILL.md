---
name: sb-writer
description: 'Writes, reviews or adjusts the Storybook stories of a component: each story in its group (Default, Compositions, Layouts, Variants, Sizes, States, Behaviors), one file per group, proved by the story tests. Use whenever a request is about a Storybook story or a *.stories.tsx file, even if Storybook is not named: "write the stories for Button", "add a disabled story", "review these stories", "why is this story not in the sidebar", "split this stories file", "run the story tests", "prove this play can fail", a play function that fails or proves nothing, or a migration of stories to CSF 4. A review reads and reports, and changes nothing. Not for writing or fixing the component itself (react), browser journeys of a spec (playwright-bdd) or unit tests written as code (bun-test).'
tags:
  - skill
  - storybook
  - frontend
  - review
---

# sb-writer

Write the stories of one component, or review the ones it has: a `Default`
story at the root and up to six groups under it, one file per group, each
story proven by the tests. The skill needs no other skill: its rules are in
`references/` and its scripts in `scripts/`.

## References

Read each file whole at the step that names it; each rule is written in one
of them only.

| File | Holds | Read at |
| --- | --- | --- |
| [project.md](references/project.md) | the project's facts, the notes and the report | first, for every request |
| [decision-matrix.md](references/decision-matrix.md) | what each group is, and the questions that give a story its group and name | Write step 4; Review |
| [architecture.md](references/architecture.md) | folder, files, titles, what the fixtures and the harness hold, tags | Write step 5; Review |
| [story-rules.md](references/story-rules.md) | how one story is written | Write step 5; Review |
| [csf.md](references/csf.md) | the syntax, in CSF 4 and CSF 3 | Write step 5; Review |
| [plays.md](references/plays.md) | how a `play` is written and what to prove | Write steps 2 (§ What to prove) and 6; Review |
| [network-mocks.md](references/network-mocks.md) | a component that fetches | Write step 4 and Review, when it fetches |
| [tests.md](references/tests.md) | running the tests, the flip proof, weak plays | Write step 7; Review (§ 6); a test request |
| [review.md](references/review.md) | the divergences, how they are adjusted, the migration to CSF 4 | Review |

## Which way to go

| Request | Do |
| --- | --- |
| Write or add stories | § Write |
| Review, audit or check existing stories | § Review; nothing is changed |
| Fix, adjust or split existing stories | § Review, then its adjustment |
| Run the story tests, prove a play, "why does this story fail?" | project.md §§ 1-5, then tests.md §§ 1-8. No fix applied, no file left changed. |
| "Which plays are weak?" | project.md §§ 1-5, then tests.md § 6. Nothing runs. |
| Migrate to CSF 4 | review.md § 8 |
| A question ("where does this story go?") | project.md §§ 1-5, answer from decision-matrix.md and architecture.md, and stop |
| No Storybook, or CSF 2 | Stop as project.md § 3 and § 4 say |
| The unit gets no stories (architecture.md § What gets stories) | Stop and say so |

## Write

1. **Read the project.** Do [project.md](references/project.md) §§ 1-6.
2. **Read the component.** Open its source (the import a neighbour story
   uses, or the package's `exports`) and write down:
   - its look, scale and placement props, with their values and defaults;
   - the states of decision-matrix.md § 8 it ships, and how each is set;
   - its optional parts, each part's own look props, and the parts its body
     can be made of (decision-matrix.md § 7, Compositions);
   - what it repeats, or its regions, and the props that move them
     (decision-matrix.md § 7);
   - whether it fetches;
   - the headless library under it, and its version;
   - the guarantees plays.md § What to prove lists for its kind.
3. **Read the existing stories.** From the Storybook workspace:

   ```sh
   grep -rl "<component name or import path>" <the folders the stories globs cover> --include='*.stories.*'
   node <scripts>/list-stories.mjs <files or folder>
   ```

   - None found: go on.
   - Some found: write only what the request asks for and they do not
     cover. Reuse their fixtures and the layer of their title. A new story
     goes in its group's file, created when missing; the stories already
     there keep their file, name and content. Divergences seen on the way
     are named in one line of the report, with the offer of a review.
4. **Plan.** With [decision-matrix.md](references/decision-matrix.md),
   write the plan table of its § 6: one row for each prop value, state,
   part and guarantee of step 2, and one for each item of the request, each
   with the question that decided it and its evidence. A request for named stories on a component that has some
   gets rows for those only. Tell the person first what will not be delivered (a hover
   look without the addon, a fetching component with no mock setup, a prop
   the component does not have), then write the rest.
5. **Write the files** of the plan, in the project's format:
   - the folder, titles, fixtures and tags of
     [architecture.md](references/architecture.md);
   - each story as [story-rules.md](references/story-rules.md) says;
   - the syntax of [csf.md](references/csf.md).

   Order: the sample data, the root file with its render, then one group
   file per group that has a row. The harness file comes last, only when a
   `play` or a measure needs one.
6. **Write the plays** of the Behaviors rows, with
   [plays.md](references/plays.md), and the measures file when a row needs it.
7. **Check**, in this order. Fix what your files cause; report the rest.

   | Check | How | Passes when |
   | --- | --- | --- |
   | Format and lint | the project's own tool, on the files you wrote only: the one its `package.json` scripts call (`biome check --write <files>`, `prettier --write <files>`, `bun fmt <files>`). A tool the project does not install is not run: `npx` and `bunx` would download a package of that name. | clean. A line it rewrites in a file you did not create is kept and named in the report. |
   | Types | the project's type check, output written to `<tmp>/typecheck.txt`, then `grep -F '<folder>/' <tmp>/typecheck.txt` | no line for your files. Errors elsewhere are reported, not fixed. |
   | Render | read the exports of `<component>-fixtures`, and `grep -lE "harness['\"]" <files>` | the fixtures export no component other than a decorator that sizes the canvas; the grep prints the Behaviors and Measures files only. |
   | Sidebar | `grep -nE "['\"]!dev['\"]" <files>`, and `list-stories.mjs --preview-tags <the preview's tags> <files>` | the grep prints the measures file only; the list ends with as many `without dev` as that file has stories, and counts every story of the plan. In a file that existed, only your stories count. |
   | Tests | [tests.md](references/tests.md) §§ 1-4 on your folder, in every theme | every story you wrote passes; a failure is read and fixed as its § 4 says. |
   | Flip proof | tests.md § 5, for every `play` you wrote | every play is `proved`. |
   | Plan | read each file against the plan | every row has its story, in its group and file. |
   | Story gates | project.md § 6 step 3 | each line classified. |

   Without the Vitest addon the Tests and Flip proof rows do not run
   (project.md § 4).
8. **Report**, as project.md § 9 says.

## Review

1. **Find the stories**: the component's folder, or the story files that
   import it (Write step 3). None: nothing to review; say so and offer to
   write them. Several components: one at a time.
2. **Review** as [review.md](references/review.md) §§ 1, 3 and 7 say. Each
   divergence has its `file:line`, its row and the change that solves it.
3. **Adjust** only when the request asks for the change: review.md §§ 1-7.
   The component is never changed.
