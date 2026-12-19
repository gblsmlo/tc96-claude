---
name: tanstack-router
description: Writes TanStack Router code (routes, Link, search params, loaders, guards, lazy routes). Not for remote data freshness or mutations (tanstack-query) or a verdict on existing code (tanstack-review).
docs:
  - /websites/tanstack_router
  - ../../docs/tanstack/tanstack-router.md
  - ../../docs/tanstack/tanstack-router-routing-concepts.md
  - ../../docs/tanstack/tanstack-router-file-based-routing.md
  - ../../docs/tanstack/tanstack-router-route-matching.md
  - ../../docs/tanstack/tanstack-router-virtual-file-routes.md
  - ../../docs/tanstack/tanstack-router-route-trees.md
  - ../../docs/tanstack/tanstack-router-navigation.md
  - ../../docs/tanstack/tanstack-router-search-params.md
  - ../../docs/tanstack/tanstack-router-data-loading.md
  - ../../docs/tanstack/tanstack-router-route-context-and-code-splitting.md
tags:
  - skill
  - tanstack-router
  - react
rules:
  - REACT-EFFECT
  - TSR-LOAD
  - TSR-NAV
  - TSR-SEARCH
hooks:
  PostToolUse:
    - matcher: "Edit|Write|MultiEdit"
      hooks:
        - type: command
          command: 'bash -c ''for d in "$CLAUDE_PROJECT_DIR/.claude/hooks" "${CLAUDE_PLUGIN_ROOT:-/nonexistent}/hooks"; do [ -x "$d/biome-format.sh" ] && exec "$d/biome-format.sh"; done; exit 0'''
---

# tanstack-router

Write or change routes, navigation, URL state and route loading. The rule bodies live only in the
docs notes below; this file routes to them and says what to check. For a signature in the
installed version, query Context7 with the id in `docs:`.

## References

Open only the row's note. The project's convention (file-based or code-based, `routeTree.gen.ts`
or `addChildren`) decides where code goes: read one existing route before writing.

| File | Holds | Read at |
| --- | --- | --- |
| [router hub](../../docs/tanstack/tanstack-router.md) | § 5 decision trees, § 5.1 route guards, § 6.1 canonical IDs and aliases | step 1, when a tree decides; step 2 |
| [routing-concepts](../../docs/tanstack/tanstack-router-routing-concepts.md) | route types and their matrix | step 1, row "Define or nest a route" |
| [file-based-routing](../../docs/tanstack/tanstack-router-file-based-routing.md) | the file-name grammar and generator | step 1, row "Define or nest a route" (§ 2) |
| [route-matching](../../docs/tanstack/tanstack-router-route-matching.md) | which route wins | step 1, row "Why a URL matches" |
| [virtual-file-routes](../../docs/tanstack/tanstack-router-virtual-file-routes.md), [route-trees](../../docs/tanstack/tanstack-router-route-trees.md) | a tree outside the folder convention | step 1, row "Tree outside the folder convention" |
| [navigation](../../docs/tanstack/tanstack-router-navigation.md) | `Link`, `navigate`, `redirect` | step 1, row "Navigate" (§ 2, § 5) |
| [search-params](../../docs/tanstack/tanstack-router-search-params.md) | `validateSearch`, reading and updating search | step 1, row "Search params" (§ 2-6, § 9) |
| [data-loading](../../docs/tanstack/tanstack-router-data-loading.md) | `loader`, `loaderDeps`, `beforeLoad`, the Query integration | step 1, row "Load route data" (§ 2-8) |
| [route-context-and-code-splitting](../../docs/tanstack/tanstack-router-route-context-and-code-splitting.md) | router context, `.lazy`, `autoCodeSplitting` | step 1, rows "Guard a route" (§ 2-4) and "Split the bundle" (§ 6-9) |
| [../tanstack-review/scripts/probes.sh](../tanstack-review/scripts/probes.sh) | the probes of this family | step 3 |
| project `docs/foundations/` and `docs/stack/` | the rules in force for the prefixes in `rules:`; the plugin note is the fallback | before the first step |

## When this skill stops or hands over

| Case | Do |
| --- | --- |
| The remote data itself: freshness, invalidation, optimism | `tanstack-query` |
| Why existing route code misbehaves, or a review of it | `tanstack-review` |
| The inside of a component | `react-developer` |
| Where a file lives in the feature | `react-structure` |
| A multi-step form (the step is the URL's, the values are the form's) | `react-form` to choose the library; `react-hook-form` or `tanstack-form` to write it |
| A question only | Answer from the note's section with its ID. Write nothing. |
| The project's doc for a prefix in `rules:` has another major version, or lists the rule in `local-changes` | Follow the project and report the difference. |

## Steps

1. **Pick the task and read its note.** The check column is what must hold before step 3.

   | Task | Read | Passes when |
   | --- | --- | --- |
   | Define or nest a route | routing-concepts; file-based-routing § 2 | route type chosen from § 8's matrix (`TSR-ROUTE-*`); file name yields the intended path (`TSR-FILE-*`) |
   | Why a URL matches | route-matching | specificity, never declaration order (`TSR-MATCH-*`) |
   | Tree outside the folder convention | virtual-file-routes, route-trees | `TSR-VIRTUAL-*`, `TSR-TREE-*` |
   | Navigate | navigation § 2, § 5 | `to` is a route path, params in `params`, query in `search` (`TSR-NAV-01`); a destination known at render is `<Link>` (`-02`); relative `to` has `from` (`-03`) from `Route.fullPath` (`-04`); navigation that consumes the route (post-login, post-submit) uses `replace: true` (`-09`) |
   | Search params | search-params § 2-6 | `validateSearch` on every route that reads search (`TSR-SEARCH-01`); read with `useSearch` only (`-02`); every key defines absent **and** invalid (`-03`); one-key updates use the function form with a spread (`-07`); Zod v3 `.catch` needs `fallback` (`-05`) |
   | Load route data | data-loading § 2-8 | first-render data from `loader`, never `useEffect` (`TSR-LOAD-01`); `loaderDeps` returns only the keys the loader reads (`-03`, `-04`); `beforeLoad` holds context, guard and redirect, never screen data (`-05`); `errorComponent` per loader route or a router default (`-09`); with Query: a cache-respecting read (`ensureQueryData`, or `queryClient.query({ ...opts, staleTime: 'static' })` where the installed types deprecate it) + shared `queryOptions` + `defaultPreloadStaleTime: 0` (`-14`, `-15`, `-16`) |
   | Guard a route | the router hub § 5.1; route-context-and-code-splitting § 2-4 | `throw redirect(...)` in `beforeLoad`, never `navigate` in an effect (`TSR-LOAD-06`); auth reaches `beforeLoad` through router context (`TSR-CTX-*`); the return target is validated as an internal path (search-params § 9) |
   | Split the bundle | route-context-and-code-splitting § 6-9 | split the component, never the critical `loader`; the convention the project already uses (`TSR-SPLIT-*`) |

2. **Cite the canonical ID.** `TSR-LOAD-01` is `REACT-EFFECT-06`, and `TSR-NAV-08` is
   `TSR-LOAD-14`; the router hub § 6.1 lists them.

3. **Self-check.**

   ```bash
   bash "${CLAUDE_SKILL_DIR}/../tanstack-review/scripts/probes.sh" src router
   bunx tsc --noEmit
   ```

   A type error on `to`, `params` or `search` is the router saying the path or schema is wrong:
   fix the declaration, never cast. Treat each probe hit in a file you touched as a defect to fix
   or justify.

## Report

Each route decision with its ID, then what you did not verify.

## Related skills

| Situation | Skill |
| --- | --- |
| Remote data, invalidation, optimism | `tanstack-query` |
| A review or a symptom in existing code | `tanstack-review` |
| The inside of a component | `react-developer` |
