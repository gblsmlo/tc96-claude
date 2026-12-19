---
name: elysia-eden
description: "Wires a TypeScript client to an Elysia API with Eden: app type, treaty config, errors by status, TanStack Query, pagination, tests (ELYSIA-TYPE). Server schemas: elysia-schema; other languages: elysia-openapi; cache policy: tanstack-query."
tags:
  - skill
  - elysia
  - frontend
  - backend
docs:
  - /websites/elysiajs
  - ../../docs/elysia/elysia-eden.md
  - ../../docs/elysia/elysia-schema-and-validation.md
# Before finishing, run bunx tsc --noEmit and bun test; the result goes into the Delivery block.
rules:
  - ELYSIA-APP
  - ELYSIA-CORE
  - ELYSIA-LIFE
  - ELYSIA-TYPE
hooks:
  Stop:
    - hooks:
        - type: command
          command: 'bash -c ''for d in "$CLAUDE_PROJECT_DIR/.claude/hooks" "${CLAUDE_PLUGIN_ROOT:-/nonexistent}/hooks"; do [ -x "$d/bun-verify.sh" ] && exec "$d/bun-verify.sh"; done; exit 0'''
          timeout: 900
---

# elysia-eden

Eden's promise is that the server's type is the client's type, with no code generation. The promise holds, and its defaults quietly work against a React app: errors resolve instead of throwing, so TanStack Query reports success on a 404; date strings become `Date` at runtime while the type still says `string`, so every refetch re-renders; a thrown error is retried even when it is a 401. This skill wires the client so the type, the runtime and the cache agree, and proves it with a forced error.

## References

Never load the routing, lifecycle or OpenAPI notes for client work.

| File | Holds | Read at |
| --- | --- | --- |
| [Eden](../../docs/elysia/elysia-eden.md) | config, the return union, the Query bridge, tests, the `any` table; the body of every Eden rule (`ELYSIA-TYPE-08` to `11`, `13` to `17`) | steps 1 to 5 |
| [Schema and validation](../../docs/elysia/elysia-schema-and-validation.md) § 5 | the server's `response` map | step 3, only when the map must change for the client to see a status |
| Context7, the library in `docs:` (topics `eden treaty`, `eden config`, `eden response`, `eden fetch`, `eden unit test`) | API signatures; the rule and its ID come from the notes above | any step, for a signature |
| [patterns.md](references/patterns.md) | shapes that passed a test: the client module, `unwrap`, narrowing, `queryOptions` with retry, a typed mutation error, pagination, both test forms | steps 2 to 5 |
| [any-and-drift.md](references/any-and-drift.md) | when the client turns `any` or loses a route: causes, commands, the monorepo alias trap | step 1, when the type degraded |
| [antipatterns.md](references/antipatterns.md) | the grid: antipattern, what happens, ID, doc section | step 5 |
| [id-map.md](references/id-map.md) | every `ELYSIA-*` ID and where its body lives | before citing an ID |
| `scripts/self-check.sh` | the AST scan (group `eden`), `strict` in every tsconfig, one `elysia` version across the workspace | step 5 |
| project `docs/foundations/` and `docs/stack/` | the rules in force for the prefixes in `rules:`; the plugin note is the fallback | before the first step |

## When this skill stops or hands over

| Case | Do |
| --- | --- |
| A question only ("why is `data` null?") | Answer from the Eden note § 3 with the rule ID. Write nothing. |
| The server's schemas and `response` maps the client is typed from | `elysia-schema`. |
| A status that should appear on the client but is thrown on the server | `elysia-build` (`ELYSIA-CORE-03`). |
| Clients that are not TypeScript, or a published contract | `elysia-openapi`. |
| `staleTime`, invalidation strategy, optimistic updates | `tanstack-query`. |
| The React form around a mutation | `react-form`. |
| The project's doc for a prefix in `rules:` has another major version, or lists the rule in `local-changes` | Follow the project and report the difference. |

## Steps

1. **Fix the contract: one type, imported as a type.** The server ends its chain with `export type App = typeof app` (`ELYSIA-APP-05`); the client imports it with `import type` (`ELYSIA-TYPE-14`). Both sides: `strict: true`, TypeScript >= 5.0, one `elysia` version (`ELYSIA-TYPE-11`). In a monorepo, expose the type from the server package's `exports` so the client resolves the same file the server compiles.
2. **Configure one client, once.**
   - `parseDate: false` when the data feeds TanStack Query (`ELYSIA-TYPE-10`).
   - Credentials through `headers: () => ...`, or `fetch: { credentials: 'include' }` for cookie sessions; never repeated per call.
   - An `onResponse` that only logs returns `undefined` (`ELYSIA-TYPE-17`).
   - One error policy for the whole client: results you check (the default), or `throwHttpError: true`.
3. **Read the result by status.** `data` is `null` for every status >= 300, redirects included (`ELYSIA-TYPE-08`). The error is a union by status with `value` typed per status, and it includes `422` for any route with a schema or a path param. At runtime it is an `EdenFetchError` whose `message` is `"[object Object]"`: narrow on `error.status`, read `error.value`, never `instanceof` or `.message` (`ELYSIA-TYPE-15`). A status missing from the union is a server problem: absent from the `response` map and thrown rather than returned (`ELYSIA-TYPE-06`, `ELYSIA-CORE-03`).
4. **Wire TanStack Query.**
   - Unwrap once in every `queryFn` and `mutationFn`: `if (error) throw error; return data` (`ELYSIA-TYPE-09`). Otherwise a 404 is a `success`.
   - Once thrown, 4xx are retried by default: `retry: (n, e) => e.status >= 500 && n < 3` (`ELYSIA-TYPE-16`).
   - Type a mutation's error with `Treaty.Error<typeof api.orders.post>` so `create.error.status === 409` narrows `value` for the form.
   - Lists answer `{ items, total, hasMore }` (`ELYSIA-TYPE-13`).
   - The `queryKey` is yours, not Eden's.
5. **Prove it.**

   | Check | How | Passes when |
   | --- | --- | --- |
   | Forced failure | a 404 and a 409 through the client | the 404 ends in `isError` after one call; the 409 reaches the form with its typed body |
   | Test form | `treaty(app)` (server-side, no network), or the production client with a `fetcher` that calls `app.handle(new Request(input, init))`; origin `http://localhost`, since a one-label host answers 404 | the test runs without a port |
   | AST scan | `bash "${CLAUDE_SKILL_DIR}/scripts/self-check.sh" .` | no `high` line; each `candidate` read |
   | Types | `bunx tsc --noEmit` in the server and the client package; it is the only contract check Eden has | exit 0 in both |
   | Tests | `bun test` | exit 0 |

## Report

The client config and why, each error status the UI handles, every rule ID written in full (`ELYSIA-TYPE-09`, never `-09`), the test that forces a failure and its result, and what you did not verify: a client package on another `elysia` version shows up only at its next upgrade. End the response with this block, every line filled; a line you cannot fill says why.

```
Changed: <each file, and what it does now>
Rules applied: <each ID written in full, e.g. `ELYSIA-TYPE-01`, with where it applies>
Statuses narrowed: <each status the client reads, with the field it reads>
Checks run:
  $ bunx tsc --noEmit   -> <"clean", or the errors verbatim>
  $ bun test            -> <the summary line verbatim, e.g. "12 pass, 0 fail">
  $ <the skill's self-check, when it ran> -> <its summary>
Not verified: <what no command proved>
```
