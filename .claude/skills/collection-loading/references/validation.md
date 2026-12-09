# Independent validation

The session that built the change is anchored on it. The validation runs in a fresh context that never saw the conversation. In the Claude desktop app that is a separate session; elsewhere, an agent that has only the brief.

## What lemind found

These are the causes found on tasks. Check them first on the next route.

- **The block re-renders every row on a filter change.** The tc96 `Tasks` block passed `renderListRecord={renderTasksListRow(context, groupBy)}`, which creates a new renderer on every render. `ListViewItem` skips a render only when both the row and the renderer are stable, so the 20 old rows rendered again, about 68 ms of a 95 ms commit.
  - The trigger was the filter state, not `pending`. The dimming is a CSS class and costs almost nothing.
  - Memoizing the renderer brought rows −1.4% and total commit time +12%/+17%. The fix belongs in tc96-ui.
  - The kanban card renderer has the same shape.
- **The shell re-renders on a search-only navigation.** The router recreates its context object on every navigation, and a layout that calls `Route.useRouteContext()` reads the whole object. That cost about 15 ms of shell components per commit.
  - Fix: `Route.useMatch({ select })` over JSON fields, with `structuralSharing: true`.
  - On its own it stays inside the noise; with the block fix it took the commit from about 35 ms to 23 ms.
  - It touches every route, so it is its own PR.
- **What stays.** After both fixes, the commit that applies the filter was still about 23 ms, over the 16 ms limit.
  - 17 ms of it is in the block: the toolbar 7 ms, the list frame 8 ms.
  - Inference: closing that gap needs memoized `ListGroup` and menus in the shared tc96 patterns.
- **Rejected without measuring: a short wait in the browser loader.** It breaks the loader test, and the filter feedback at +1200 ms would exceed 150 ms.

## Profiling a miss

`scripts/diag.ts` takes the same arguments as `measure.ts`. For every commit of the filter change it records:

- the components that rendered, by count and self time (`selfBaseDuration`);
- the inclusive time of the landmark components (`LANDMARKS=`, a comma-separated list of names);
- which props of each landmark changed.

A commit that re-renders the old rows shows the row component's count equal to the page size while `busy=true`. A prop listed as changed with no real change in value marks an unstable reference.

## Brief

Fill the placeholders. Send the brief only after the branch has a commit.

> You are an independent validator. Do not trust the implementer's conclusions; check them yourself.
>
> **Task:** validate the `<c>` collection-loading change on branch `<branch>` (commit `<sha>`, diff against `<base>`) against issue `<repo>#<n>`. Read the issue body and every comment first.
>
> **Deliver:**
>
> 1. A verdict on the approach. Run `react-review` and `tanstack-review` on the diff and check placement with `feature-scaffold`. Two departures are the owner's decisions, not findings: the loader waits only on the server, and the list is read with `useQuery` + `keepPreviousData`. Give each finding with `file:line` and its rule ID.
> 2. A diagnosis of every target the branch misses, using `diag.ts` profiler data. Prove or refute the round's hypothesis.
> 3. Candidates ranked by measured effect. Prototype each one on your own branch and measure it with `measure.ts`. Stop when every target is met, or when no approach moves the numbers, and say which.
>
> **Measuring:** `<the measure.ts command>`, with outputs under `<temp>/<task>/validation/`. That folder's parent belongs to the orchestrator: delete nothing there. Start the stack from your checkout after checking the ports, and stop it at the end. Never reseed or reset the shared database. Re-measure the branch yourself before comparing.
>
> **Rules:**
>
> - Do not edit `packages/ui/src/{blocks,patterns,helpers}` except to measure. Label such a change "needs a tc96-ui change" and keep it out of the recommended commits.
> - Do not change test assertions. The tests `<the loading and error test files>` must keep passing.
> - Run one heavy process at a time. No push, no PR, no `git stash`.
>
> **Done when:** you reply with the verdict, the diagnosis with its evidence, the candidate table against the baseline and the targets, the commits of the recommended change, and a clear outcome. Then confirm that the stack is down and the ports are free.

Disk can run short. If no new worktree fits, the validator can work in the builder's worktree on a branch of its own, while the orchestrator stays out of that folder until the validator is done.
