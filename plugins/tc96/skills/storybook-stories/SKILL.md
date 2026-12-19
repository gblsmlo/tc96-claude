---
name: storybook-stories
description: Writes new stories for a component, each in its group (Default, Layouts, Variants, Sizes, States, Behaviors), one file per group, and proves them with the tests. If stories already exist, runs storybook-audit first.
tags:
  - skill
  - storybook
  - frontend
---

# storybook-stories

Write the stories of one component: a `Default` story at the root and up
to five groups under it, one file per group, each story proven by the
tests.

## References

The rules are in `references/`, shared with the other storybook skills.
Read each one whole at the step that names it; each rule is written in
one of them only.

| File | Holds | Read at |
| --- | --- | --- |
| [project.md](references/project.md) | the project's facts, the notes and the report | step 1 |
| [decision-matrix.md](references/decision-matrix.md) | which story, in which group, under which name | step 4 |
| [architecture.md](references/architecture.md) | folder, files, titles, fixtures, tags | step 5 |
| [story-rules.md](references/story-rules.md) | how one story is written | step 5 |
| [csf.md](references/csf.md) | the syntax, in CSF 4 and CSF 3 | step 5 |
| [plays.md](references/plays.md) | how a `play` is written and what to prove | step 2 (§ What to prove), step 6 |
| [network-mocks.md](references/network-mocks.md) | a component that fetches | step 4, when it fetches |

## When this skill stops or hands over

| Case | Do |
| --- | --- |
| A question ("where does this story go?") | Do project.md §§ 1-5, answer from decision-matrix.md and architecture.md, and stop. |
| A request to run tests or prove a play | `storybook-test`. |
| A request to migrate to CSF 4 | `storybook-audit` § 8. |
| No Storybook, or CSF 2 | Stop as project.md § 3 and § 4 say. |
| The unit gets no stories (architecture.md § What gets stories) | Stop and say so. |
| The component already has stories | Step 3: `storybook-audit` first. |

## Steps

1. **Read the project.** Do [project.md](references/project.md) §§ 1-6.
2. **Read the component.** Open its source (the import a neighbour story
   uses, or the package's `exports`) and write down:
   - its look, scale and placement props, with their values and defaults;
   - the states it ships and how each is set (a prop, an attribute,
     `:hover`, an interaction);
   - its optional parts, and each part's own look props;
   - whether it fetches;
   - the headless library under it, and its version;
   - the guarantees plays.md § What to prove lists for its kind.
3. **Look for existing stories.** Skip this step when `storybook-audit`
   sent you here. From the Storybook workspace:

   ```sh
   grep -rl "<component name or import path>" <the folders the stories globs cover> --include='*.stories.*'
   node <scripts>/list-stories.mjs <files or folder>
   ```

   - Some found: when the request cannot be delivered at all (a hover
     look without the addon), say so and ask before auditing. Otherwise
     run `storybook-audit` on the component's folder to its end. Then write only what the request asks for and those stories do
     not cover. One report for both.
   - None found: go on.
4. **Plan.** With [decision-matrix.md](references/decision-matrix.md),
   write the plan table of its § 6: one row for each prop value, state,
   part and guarantee of step 2, and one for each item of the request.
   Tell the person first what will not be delivered (a hover look without
   the addon, a fetching component with no mock setup, a prop the
   component does not have), then write the rest.
5. **Write the files** of the plan, in the project's format:
   - the folder, titles, fixtures and tags of
     [architecture.md](references/architecture.md);
   - each story as [story-rules.md](references/story-rules.md) says;
   - the syntax of [csf.md](references/csf.md).

   Order: the fixtures, the root file, then one group file per group that
   has a row.
6. **Write the plays** of the Behaviors rows, with
   [plays.md](references/plays.md).
7. **Check**, in this order. Fix what your files cause; report the rest.

   | Check | How | Passes when |
   | --- | --- | --- |
   | Format and lint | the project's tool on your folder only: `biome check --write <folder>`, `prettier --write <folder>`, `eslint --fix <folder>` | clean. A line it rewrites in a file you did not create is kept and named in the report. |
   | Types | the project's type check, output written to `<tmp>/typecheck.txt`, then `grep -F '<folder>/' <tmp>/typecheck.txt` | no line for your folder. Errors elsewhere are reported, not fixed. |
   | Sidebar | `grep -rnE "['\"]!dev['\"]" <folder>`, and `list-stories.mjs --preview-tags <the preview's tags> <folder>` | the grep prints nothing; the list ends with `0 without dev` and counts every story of the plan. |
   | Tests | `storybook-test` §§ 1-4 on your folder, in every theme | every story passes; a failure is read and fixed as its § 4 says. |
   | Flip proof | `storybook-test` § 5, for every `play` you wrote | every play is `proved`. |
   | Plan | read each file against the plan | every row has its story, in its group and file. |
   | Story gates | project.md § 6 step 3 | each line classified. |

   Without the Vitest addon the Tests and Flip proof rows do not run
   (project.md § 4).
8. **Report**, as project.md § 9 says.
