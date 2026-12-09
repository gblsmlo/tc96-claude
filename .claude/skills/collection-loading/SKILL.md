---
name: collection-loading
description: 'Use when a collection route of a TanStack Start admin born from tc96-mono blocks the navigation on its loader and has to show skeleton rows instead — "make the list load without blocking", "show skeleton rows while the collection loads", "refactor the agenda route like tasks", "the page freezes on navigation until the list arrives", "keep the rows on screen while a filter reloads". Measures first (a success metric with targets and guardrails, a baseline on main, an issue that holds both), then moves the route to the decided pattern inside the feature-scaffold layers (the loader prefetches and waits only on the server, the route page reads the list with `useCollectionQuery` and `keepPreviousData` and the catalogs with `useCatalogQuery`, the empty page only when nothing is loading, the tc96 block gets `pending`), keeps the error standard (a refused list still reaches the router''s error page), measures again with the bundled Playwright script, has an independent session validate and profile the result, and opens the PR. Not for a single-item route (`$id`, a detail page), a new feature (feature-scaffold), Suspense boundaries and streaming (react-bundle), a slow component with no loading change (react-component-performance), or the tc96 block itself (tc96-ui).'
source: "lemind #596 / PR #597 (tasks), 2026-12-09"
tags:
  - skill
  - react
  - tanstack
  - performance
  - refactor
---

# collection-loading

> **Source:** the refactor of the tasks list in lemind (issue #596, PR #597, 2026-12-09): the metric, the pattern, the merge with the error standard of feature-scaffold and the independent validation, as they were measured. TanStack Query's [placeholderData](https://tanstack.com/query/latest/docs/framework/react/guides/placeholder-query-data) and Router's [data loading](https://tanstack.com/router/latest/docs/framework/react/guide/data-loading) guides. The repository's `AGENTS.md` wins where it differs. The code is in [pattern.md](references/pattern.md), the metric in [metric.md](references/metric.md), the validation in [validation.md](references/validation.md).

Moves one collection route from a loader that awaits every read to a route that renders at once and lets the collection say it is loading. The route keeps feature-scaffold's layers, with two departures the owner decided for collections:

- **The loader waits only on the server.** `awaitOnServer` returns the reads to the router during SSR, so the HTML holds the rows, and returns nothing in the browser, so a client navigation renders at once.
- **The list is read with `useQuery` + `keepPreviousData`** (`useCollectionQuery`), not `useSuspenseQuery`. On a filter change the old rows stay, dimmed and busy, instead of suspending into a fallback.

```
click ─► route file (loader: reject a cached refusal; prefetch<C>Page → awaitOnServer[prefetchQuery…])
      ─► route page (useCollectionQuery(list) → { data, loading }; useCatalogQuery(catalog, fallback); rejectForbidden(data ?? EMPTY_PAGE))
      ─► page of a state (empty page only when !loading) ─► screen ─► tc96 block (pending={loading}, <catalog>Loading)
first read: skeleton rows · reload: the rows read, dimmed, aria-busy, bulk actions off · refusal: the router's error page
```

## Scope

| The question is… | Go to |
| --- | --- |
| **a collection route blocks the navigation; show skeleton rows** | **this skill** |
| a new feature, its layers and files | `feature-scaffold` |
| a detail route (`$id`), a record preview | `feature-scaffold` (`useSuspenseQuery` stays) |
| a slow component, no loading change | `react-component-performance`, `react-audit` |
| the tc96 block re-renders too much | a change in tc96-ui, installed with the tc96 CLI |
| a review of the diff | `react-review`, `tanstack-review` |

## Rules

1. **Metric before code.** No file of the route changes before the metric, the baseline and the issue exist ([metric.md](references/metric.md)).
2. **Same script, same data, both sides.** The baseline and the result come from the same script against the same rows. If the shared database has less than a page of rows, add rows through the api, never by reseeding a shared database.
3. **The tests are the source of truth.** Never bend an assertion. The repository's loading tests (skeleton on the first read, rows kept and busy on reload, bulk actions off, the loader returns nothing in the browser) and its error tests (a refused list is thrown) must pass.
4. **A refusal still throws.** `useCollectionQuery` throws only when there is no data, so `select: rejectForbidden` would be swallowed. Throw during render and in the loader, as [pattern.md § Refusals](references/pattern.md#refusals) shows.
5. **Blocks are installed, not edited.** A fix inside `packages/ui/src/blocks` or `patterns` is prototyped only to measure, labeled "needs a tc96-ui change", and left out of the PR.
6. **One route per PR.** Each route has its own metric, issue and PR. Shared helpers (`use-collection-query.ts`) land with the first route that needs them.

## Step 0 — Confirm the target

```bash
bash "${CLAUDE_SKILL_DIR}/scripts/probe.sh" .                 # every route loader that awaits its reads
bash "${CLAUDE_SKILL_DIR}/scripts/probe.sh" . <feature>       # one feature against the pattern
```

The probe lists loaders that `await` reads, says whether `features/core/query/use-collection-query.ts` exists, and, for a feature, which pieces of the pattern are missing. A route that renders one item (`$id`) is not a collection: stop. Then read:

- the repository's `AGENTS.md` (scoped test commands, dev stack, database rules, who commits);
- the route file, its route page, its page of a state and the screen that mounts the tc96 block;
- whether the block accepts `pending` and a `<catalog>Loading` prop (`grep -n "pending" packages/ui/src/blocks/<block>/*.tsx`). With no `pending`, the block needs a tc96-ui change first: stop and report.

## Step 1 — Metric, baseline and issue

Follow [metric.md](references/metric.md):

1. Pick the two interactions: the navigation into the route, and the most common filter change.
2. Make sure the data fills at least one page. Add rows through the api if not, and record their ids.
3. Start the dev stack from a checkout of `main` (no other stack on the ports), run `scripts/measure.ts` with `LABEL=baseline`, and stop the stack.
4. Open the issue with the metric, the conditions, the baseline table and the targets.

## Step 2 — Implement

Delegate to a builder (Sonnet) with the brief in [pattern.md § Brief](references/pattern.md#brief). Order:

1. `features/core/query/use-collection-query.ts`: create it from [pattern.md](references/pattern.md#the-shared-helpers) if the probe says it is missing.
2. `features/<c>/lib/prefetch-<c>-page.ts`: `prefetch<C>Page(queryClient, deps)` over every read the old loader awaited, re-exported by `route/<c>-route.ts`.
3. The route file: the loader rejects a cached refusal and returns `prefetch<C>Page(...)?.then(reject)`. Keep `validateSearch`, `loaderDeps`, the search middlewares and `staticData.access`. Add no `errorComponent` and no `pendingComponent`.
4. `route/<c>-route-page.tsx`: the list through `useCollectionQuery`, each catalog through `useCatalogQuery` with a fallback, `rejectForbidden(data ?? EMPTY_PAGE)`, and `loading` plus `catalogsLoading` passed down.
5. `pages/<c>-page.tsx`: the empty page only when `!props.loading && page.total === 0 && !narrows(search)`.
6. The screen and the collection view: forward `loading` as the block's `pending`, and each catalog flag the block accepts.

No test file changes. No comment on a prop field.

## Step 3 — Verify and measure

- Run the repository's loading and error tests file by file. Compare the failing names with `main`'s: no test that passes on `main` may fail.
- Typecheck once, alone, after the builder is done. No new error in `src/`.
- Start the stack from the branch, run `measure.ts` with `LABEL=after-1`, and stop the stack.
- Post the round to the issue: the table against the baseline and the targets, with each miss marked.

## Step 4 — Independent validation

Start a separate session (or an agent with no access to this conversation) with the brief in [validation.md](references/validation.md#brief). It reviews the diff (`react-review`, `tanstack-review`, `feature-scaffold` placement), re-measures the branch, profiles each miss with `scripts/diag.ts`, prototypes and measures each candidate, and stops when the targets are met or no approach moves the numbers. Apply the in-scope candidates through the builder, then measure again.

## Step 5 — Ship

Open the PR when every target is met, or when the validation found no approach left inside the route's scope. The PR body states:

- the two departures from feature-scaffold;
- the result table (feedback, guardrails, empty flash, console errors) against the baseline;
- each miss, with its measured cause and where the fix belongs (a tc96-ui change, the shell);
- the tests run on `main` and on the branch, file by file;
- that the full gate and the E2E suite are CI's.

Before pushing, merge `origin/main` and run the tests again. The error standard moves often, and the loader and route page are where it conflicts.

## Report

Return the issue and PR links, and the round tables. List the rows added to the shared database, every service started (and that it is down), the worktrees left, and the follow-ups that belong to tc96-ui or the shell.

## Self-check

- [ ] The baseline was measured on `main` with the same script and rows as the result.
- [ ] The loader returns `undefined` in the browser and the reads on the server.
- [ ] A refused list reaches the router's error page: thrown in the loader when cached, and thrown during render.
- [ ] The empty page never shows while the list loads (empty flash 0 in every run).
- [ ] On a filter change the old rows stay, dimmed and `aria-busy`, with bulk actions disabled.
- [ ] No test assertion changed. No test that passes on `main` fails on the branch.
- [ ] No edit to `packages/ui/src/{blocks,patterns,helpers}` in the PR.
- [ ] The issue holds the metric, the baseline and every round. The PR says what ran and what is CI's.
