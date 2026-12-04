---
name: block-install
description: Use when a tc96-ui block or pattern must be installed into a consumer monorepo and wired to the consumer's own logic — "install the auth media panel in lemind", "port login-6 to tc96-mono", "update these blocks to the latest version", "migrate the old copy of the blocks". Generates the assembly prompt with the consumer's aliases (`bun run assembly:prompt <item> --cwd <consumer>`), runs `tc96 add` (and `tc96 init` when needed), migrates an older copy at another path, wires each page to the consumer's actions, hooks, validators, messages and routes instead of the reference fixtures, keeps the behavior the block does not cover, updates the tests the block's structure breaks, then proves the result with the consumer's own gates and a browser check, scored by an 18-check list. Not for building or changing a block inside tc96-ui, installing a theme, or publishing the CLI.
tags:
  - skill
  - tc96-ui
  - install
---

# Install a tc96-ui block in a consumer

The assembly prompt is the contract between tc96-ui and the consumer: it says where the files land, what the page mounts, which props carry the consumer's own logic, and which code is only a fixture. This skill runs that contract end to end and proves it. The worked example is the auth media panel ([references/media-panel.md](references/media-panel.md)); the scoring checklist is [references/checklist.md](references/checklist.md).

## Inputs

| Input | Example |
| --- | --- |
| Consumer repo | a worktree of the consumer, for example lemind or tc96-mono |
| Items, one family at a time | `login-6 signup-6 reset-password-6 magic-link-6` |
| tc96-ui checkout (prompt generator and local CLI) | a clone of tc96-ui at the version to install |

`tc96` below means the published CLI (`bunx @tc96/cli`) or, when the change is not released yet, `bun <tc96-ui>/dist/cli/cli.js <command> --cwd <consumer>`. A local `dist/` older than the last tc96-ui commit is rebuilt first with `bun run build` in tc96-ui (about 3 s).

## Rules

- Work in a git worktree of the consumer, never in a checkout another session uses. Do not commit unless asked.
- The consumer owns its logic. A handler calls the consumer's action or hook; `pending`, `error` and `fieldErrors` come from its state, validation and messages; every href is one of its routes. Nothing from the prompt's Reference survives in consumer code.
- A feature the consumer does not have (social providers, terms page, magic link, resend) is left out and reported. Never fake it with a no-op.
- A prop carries only what its description says. `providers` holds the consumer's real sign-in methods (a social provider, or another method it has, such as a magic link offered from the password form), each named so the block's own wording reads right (`label: 'link por e-mail'` gives "Continuar com link por e-mail"); never bend `providerContinue` or another label to make a prop carry something else.
- A test or end-to-end assertion is never loosened to pass. It changes only to follow a new label, field or structure, and that change is listed under behavior changes.
- Behavior the consumer had and the block does not cover (session check, redirect when signed in, unverified e-mail, link error alert, toasts) is kept around the block or passed through its props.
- Temporary files (prompts, logs) go in the temporary folder your instructions name, never in the consumer or tc96-ui.

## Step 1: Survey the consumer

Read before touching anything, and write the answers down; Step 4 needs them.

1. Aliases: `components.json` `aliases` (`ui`, `blocks`, `utils`) and the ui package `exports`.
2. Pages of the flow: grep the app for the routes and page components of the flow (`login`, `sign-in`, `signup`, `forgot-password`, `reset-password`) and for an earlier copy of the items (`grep -rn "blocks/.*<block-name>"`).
3. The frame around each page: the layout or wrapper that mounts it (an Astro layout, a route layout). A block that draws the whole page (`main`, its own panes) must not sit inside another page frame.
4. The consumer's logic for the flow: actions, hooks, validators, message helpers, route constants, its media or brand asset, and every view the page shows besides the form (check inbox, refused link, success state, a second sign-in method).
5. Its gates: typecheck scripts, formatter or linter config and its ignore list (`bunfig.toml [fmt]`, Biome, oxfmt, oxlint), boundary or architecture tests, and how its web app starts.
6. Its tests and end-to-end specs of the flow: grep them for the labels, headings, roles and `data-*` markers they select. Those are a contract: keep them through `labels` or record each one that must change.
7. Scope: which items get a page. An item whose flow the consumer does not support is installed only when the family needs it, with no page.

## Step 2: Generate the prompts

From the tc96-ui checkout, one prompt per item, with the consumer's aliases:

```bash
bun run assembly:prompt login-6 --cwd <consumer> > <temp>/prompt-login-6.md
```

Read each prompt whole. Its sections and what to take from each are in [references/checklist.md](references/checklist.md#reading-the-prompt). The imports it shows are already the ones the installed files use (the block category folder is dropped: `blocks/application/auth/login-6` in tc96-ui is `<blocks alias>/auth/login-6` in the consumer).

## Step 3: Install

Follow the prompt's Install section, once for the whole family:

1. `tc96 add <every item> --dry-run`. Run `tc96 init` only when the dry run stops with `Cannot find where ... points`; review its diff of the ui package `exports` and report the entries it added. If init refuses a layout it does not know (for example `cn` outside `packages/utils`), add the missing `exports` by hand.
2. `tc96 add <every item>`. Use `--overwrite` only for files that are the registry's; keep a consumer-owned file with `--yes`. The CLI's own type check may end inconclusive (for example a missing `vite/client` type) and say the install requires fixes: the consumer's typecheck in item 5 decides.
3. If Step 1 found an older copy at another path, migrate it as the prompt's Install step 5 says: diff the old and new `shared/`, re-point every importer, move local blocks that import the old `shared/` next to the new one, grep code and docs for the old path, delete the old folder.
4. Run the consumer's formatter on the installed folder, unless its ignore list excludes the folder on purpose; then leave the files as the registry wrote them.
5. Typecheck the ui package now. A failure here is an install problem, not a wiring problem: fix it before Step 4.

## Step 4: Wire each page

For each page in scope, fill this table from the prompt's Mount table and the Step 1 survey, then write the page from it:

| Prop | Role | Consumer source |
| --- | --- | --- |
| `onSubmit` | handler | the consumer's action, called with the block's values |
| `pending`, `error`, `fieldErrors` | state | the consumer's state, its messages helper, its validator |
| `*Href`, `renderLink` | route | its real routes; `renderLink` when it has a client router |
| `media`, `logo` | slot | its own asset or component, or left out |
| `labels` | labels | only keys whose text differs, from `labels.ts` of the installed folder |

- The block owns field state. When the consumer's form hook owns field state too, keep the hook's submit, validation and error mapping and drop its field state; the old form component is no longer mounted.
- Every validator the old form ran (on blur, change or submit) runs in the new submit, and its message reaches the field through `fieldErrors`, with the same text. The browser's own `required` and `type="email"` checks are not a substitute: list each validator call of the old hook and point to the line that still calls it. The block's browser checks run before `onSubmit`, so for an empty or malformed value the browser's message shows instead of the consumer's: list that under behavior changes and prompt gaps, it is a limit of the block.
- Every importer of a component or hook you remove or change is found with grep before you change it, inside the flow or not (another page may mount the old form), and is moved to the block or kept working.
- A view the consumer owns and keeps (check inbox, success, refused link) keeps its heading level, text, links and actions exactly as before; only its frame changes.
- The error alert keeps the consumer's title per flow through `labels.errorTitle` (or the block's key for it) when the old page had its own.
- Keep what the table cannot hold (Step 1 item 4 and the Rules) around the block: a session gate before it, a redirect after success, an alert or state view instead of it. A state view the block does not draw uses the consumer's own frame, styled to sit beside the block's.
- When the block draws the whole page, make the page's frame bare for that route (Step 1 item 3) instead of nesting two frames. The views the block does not draw then need a small frame of the consumer's own that mirrors the block's panes (form column, media pane hidden below `md`).
- A flow that is a view of another page (a magic link inside `/login`) keeps that shape: the page holds the view state and mounts one block per view, and the switch between views is a prop the block documents for it (a real sign-in method in `providers`).
- Logic an out-of-scope page still uses (another page mounting the old form) is extracted into a shared function both call, so the two never drift.
- Choose `labels` from the Step 1 item 6 contract first, then from the consumer's old copy.
- Compare the block with the old page, field by field and state by state, and write down every difference before touching tests: a field the block adds (a required confirm password), a heading level, a marker (`data-*`) or an action inside an alert that the block cannot carry, validation that moved from blur to submit. Then update each test and end-to-end spec those differences break, in the same change: fill the new field, follow the new heading. When a locator loses its marker, the new locator still proves the same thing: the alert role plus the exact message text the old marker stood for, never a bare role. A difference the block imposes and the consumer may not want (a lost marker, a lost action) is listed under behavior changes and under prompt gaps for tc96-ui; keep the closest equivalent the block offers and say what it is.
- Prefer the consumer's existing prop names and helpers; do not add a dependency for the page.

## Step 5: Verify

Run the prompt's Acceptance list with the consumer's own commands, scoped to what changed, each with a timeout:

1. Typecheck of the ui package and the app.
2. Formatter or linter on the installed folder and the touched pages.
3. The tests of the pages in scope. A test changes only when a label or structure it reads changed; say which and why. End-to-end specs that need services are not run here, so read each one of the flow against the new pages (every `fill`, `getByRole`, `getByLabel` and `locator`) and say in the report which you checked by reading.
4. Boundary or architecture checks, when the consumer has them.
5. `grep` the pages for every fixture name the Reference lists, for empty handlers (`() => undefined`, `() => {}`) and for the old import path.
6. Diff each page against its base version state by state (each view, each message, each link, each heading) and confirm every item of the Step 4 comparison is either kept or listed as a difference the block imposes.
7. Browser: start the consumer's web app (reuse a running one; never a second), open every page in scope at desktop width (form column and media pane side by side) and at 375 px (media pane hidden), and read the console. An error from a backend that is not running is reported as such, not fixed. Stop the server and close the page afterwards.

## Step 6: Report

Score the run with [references/checklist.md](references/checklist.md) (pass, fail or n/a per check, with evidence) and report:

- What changed: installed, moved, removed and edited files; the prop table of each page.
- Verification: each command with time and counts; the browser result per page.
- Left out on purpose: each feature the consumer lacks.
- Consumer docs that the change makes stale (an old install path, a removed component), named for the owner.
- Code the change leaves unused (components, helpers, types), each with its remaining importers (tests only, or none), for the owner to remove.
- Behavior changes the block brings: fields, headings, labels or markers that differ from the old page (for example a confirm password field, an alert without the old `data-*` marker), and each test or end-to-end spec changed for them.
- Prompt gaps: every place the prompt was wrong or silent, with the fix, so tc96-ui can improve `scripts/assembly-prompt.ts`.
