---
description: Probe hits that fire outside their scope and change an audit verdict, with how to confirm each.
---

# Probe false positives that change an audit verdict

`audit.sh` runs probes written by other skills. Read this before counting a row in the backlog.

## Heuristics that fire outside their scope

| Row | Fires on | Confirm by |
| --- | --- | --- |
| nested component (react-best-practices) | an indented `const Name = (...) =>` or `function Name(` that is a render helper, a factory or a class-like object, not a component defined inside another | checking the identifier is used as `<Name />` in the enclosing component |
| `= []` or `= {}` default (react-best-practices) | a default in a destructured parameter of a component that is not memoized and passes nothing down | checking the value reaches a memoized child, a dependency array or an Effect |
| `lazy` without Suspense (react-bundle) | a file that calls `lazy(` while the `<Suspense>` lives in a parent, layout or route | reading the ancestor; a boundary above covers it |
| page detection by path (react-bundle) | `pages/`, `routes/`, `page.tsx`, `route.tsx` files that are not pages (helpers, tests colocated, components inside a `routes/` folder) | checking the file exports the route component or loader |
| two awaits before the first return (react-bundle) | independent awaits that already run in parallel, or awaits in a loader the router parallelizes | checking whether the second await depends on the first; if not, and they are sequential, it is a finding |
| numeric `&&` in JSX (react-best-practices) | a value that is already a boolean, named like a count (`hasCount`, `isEmpty`) | reading the type |

## Rows that only mean something in context

- **`REACT-ASYNC-04`** (`lazy` in a component body) is a finding only when the call runs on render; a `lazy` inside a factory called once at module load is not.
- **`REACT-EFFECT-06`** (fetch in an Effect) is a finding unless the project has no data library and the Effect is the documented exception; with TanStack Query present it is always tier 4 material for `tanstack-query`.
- **TanStack rows** from `tanstack-review` are the owning skill's verdict, not this audit's; report them under tier 4 with its ID and defer the fix to `tanstack-query` or `tanstack-router`.

## Never a finding by itself

- A hit count.
- A tier 5 to 7 hit with no measurement: it is "suspected, unmeasured".
