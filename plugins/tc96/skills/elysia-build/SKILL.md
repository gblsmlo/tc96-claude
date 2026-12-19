---
name: elysia-build
description: Writes Elysia routes, modules, typed errors, cookies, SSE, auth plugins and app.handle tests (ELYSIA-APP, CORE, LIFE IDs). Not for schemas (elysia-schema), Eden (elysia-eden), OpenAPI (elysia-openapi), failing hooks (elysia-diagnose).
tags:
  - skill
  - elysia
  - backend
docs:
  - /websites/elysiajs
  - ../../docs/elysia/elysia-routing-and-handler.md
  - ../../docs/elysia/elysia-lifecycle-and-plugins.md
  - ../../docs/elysia/elysia.md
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

# elysia-build

Elysia's type is built by the chain itself: every `.get()`, `.use()` and `.error()` returns a new type, and that type is what the handler, the schema and the Eden client see. Most Elysia bugs are therefore silent (a hook registered one line too late, an error thrown instead of returned, a chain split into statements) and the code still compiles and runs. This skill writes the shape that keeps the type and the behaviour honest, then proves it with a test.

## References

Read the section a step names when the step is reached. Never load the schema, Eden or OpenAPI notes to write a route.

| File | Holds | Read at |
| --- | --- | --- |
| [Routing and handler](../../docs/elysia/elysia-routing-and-handler.md) | the error tree (§ 0), context, responses, errors, cookies, SSE, tests; the body of every `ELYSIA-CORE-*` rule | steps 3, 4, 6 |
| [Lifecycle and plugins](../../docs/elysia/elysia-lifecycle-and-plugins.md) §§ 0, 3, 5, 6 | plugins, hooks, `derive`/`resolve`, macros, auth; the body of every `ELYSIA-LIFE-*` rule | step 5, only when the task writes a plugin, a hook, a macro or auth |
| [Elysia](../../docs/elysia/elysia.md) §§ 3, 6 | import map, runtime limits, the text of the `ELYSIA-APP-*` rules | only when a step needs an import or an `ELYSIA-APP-*` text |
| Context7, the library in `docs:` (topics `route`, `handler`, `error handling`, `cookie`, `plugin`, `unit test`) | API signatures; the rule and its ID come from the notes above | any step, for a signature |
| [patterns.md](references/patterns.md) | five shapes that passed a test (feature module, app-level `onError`, signed session, SSE, tests) and the scoped auth plugin | steps 2 to 6 |
| [antipatterns.md](references/antipatterns.md) | the grid: antipattern, what happens, ID, doc section | step 6, before reporting |
| [id-map.md](references/id-map.md) | every `ELYSIA-*` ID and where its body lives | before citing an ID |
| `scripts/self-check.sh` | the AST scan, groups `route` and `lifecycle`; `high` is the defect, `candidate` needs reading | step 6 |
| project `docs/foundations/` and `docs/stack/` | the rules in force for the prefixes in `rules:`; the plugin note is the fallback | before the first step |

## When this skill stops or hands over

| Case | Do |
| --- | --- |
| A question only ("does `onError` catch a returned `status`?") | Answer from the routing and handler note § 0 or § 5 with the rule ID. Write nothing. |
| `body`, `query`, `params` schemas, coercion, the `response` map, `guard`, models | `elysia-schema`. |
| The frontend client: `treaty`, TanStack Query, typed errors on the client | `elysia-eden`. |
| `/openapi`, tags, security schemes, Zod in the spec | `elysia-openapi`. |
| A hook or plugin that does not run for a route | `elysia-diagnose`. |
| Which status, `Location`, idempotency or error body the protocol requires | `http-contract`. |
| The persistence the handler calls | `drizzle-schema` for tables and the client; reads and writes have no skill (`DRZ-QUERY`, `DRZ-RQB`, `DRZ-TX`). |
| The test runner itself (`bunfig.toml`, mocks) | `bun-test-build`. |
| `elysia` is not in `package.json` | Stop and say so; installing it needs the person's yes. |
| The project's doc for a prefix in `rules:` has another major version, or lists the rule in `local-changes` | Follow the project and report the difference. |

## Steps

1. **Check what dates the code.** `error` is gone; it is `status`, as an export and on the context (`ELYSIA-APP-02`). `@elysia/*` is the current npm scope, `@elysiajs/*` the legacy one, and `@elysiajs/swagger` is discontinued (`ELYSIA-APP-07`). Read the installed line first: `grep -E '"(elysia|@elysia/[a-z-]+)"' package.json`.
2. **Write the chain.**
   - One unbroken chain per instance (`ELYSIA-APP-01`): after `const app = new Elysia(); app.get(...)`, `typeof app` never sees the route, and neither does Eden.
   - A feature is an instance with a prefix, composed with `.use()`; the root ends with `export type App = typeof app` (`ELYSIA-APP-05`).
   - Order is application order (`ELYSIA-CORE-01`): a hook, `.use()` or `onError` reaches only the routes registered after it. Put them first. `onRequest` is the exception: it is global.
   - Destructure the context inline (`ELYSIA-CORE-02`); pass values, not the context, to a service.
3. **Decide each error with § 0 of the routing note.**

   | Error | Do |
   | --- | --- |
   | Expected and part of the contract | `return status(code, body)` (`ELYSIA-CORE-03`), declared in the route's `response` map so the client sees that status typed. A thrown status skips the type. |
   | A recurring domain failure | A class registered with `.error({ CODE: Class })` (`ELYSIA-CORE-08`); `status = 409` on the class is its default; `onError` narrows by `code`. |
   | Unexpected | Let it throw. The app-level `onError` logs and answers generically, never `error.message` (`ELYSIA-CORE-07`). Registered first, it runs first for every module below it, so it answers only `UNKNOWN` and `INTERNAL_SERVER_ERROR` and returns nothing for codes a module owns (patterns.md § 2). |
   | Validation failure | 422 by default, with no `onError`. |

4. **Write cookies, streams and secrets.**
   - A session cookie is signed (`cookie: { secrets, sign: ['session'] }`) and `httpOnly` (`ELYSIA-CORE-05`); a tampered one is rejected with 400.
   - In a generator handler, every `set.headers` goes before the first `yield` (`ELYSIA-CORE-06`).
   - Secrets come from `env` (from `elysia`), never literals or raw `process.env` (`ELYSIA-APP-08`, `ELYSIA-APP-09`).
5. **Write auth and plugins** (read the lifecycle note). An auth plugin's hook is `local` by default and does not reach the routes of the instance that `.use()`s it (`ELYSIA-LIFE-01`).
   - Use `resolve({ as: 'scoped' }, ...)` returning `status(401, ...)`, or a macro route by route (patterns.md § 6).
   - Never `derive` for an access decision (`ELYSIA-LIFE-02`); never `throw` to deny, it becomes 500 (`ELYSIA-LIFE-10`).
   - A plugin used by more than one instance has a `name` (`ELYSIA-LIFE-03`).
   - Validation runs before `resolve`: an anonymous request with a bad body gets 422, not 401. When 401 must come first, add a credential-presence check in `onRequest`.
6. **Prove it.**

   | Check | How | Passes when |
   | --- | --- | --- |
   | Routes tested without a server | `app.handle(new Request('http://localhost/...'))`, never a port (`ELYSIA-CORE-09`); a one-label host such as `http://x/path` answers 404 in 1.4.30 | every status the route answers is asserted |
   | Lazy or async plugin | `await app.modules` before the first request (`ELYSIA-CORE-10`) | the route exists |
   | Auth scope | a request without credentials to a route of the consuming instance (`ELYSIA-LIFE-08`) | 401 |
   | State isolation | module-level state (a `Map`, a counter, a singleton store) reset in `beforeEach`, or the app built from a factory; Bun runs every test file in one process | `bun test --randomize` passes |
   | AST scan | `bash "${CLAUDE_SKILL_DIR}/scripts/self-check.sh" .` | no `high` line; each `candidate` read |
   | Types | `bunx tsc --noEmit` (Bun runs TypeScript without type-checking) | exit 0 |
   | Tests | `bun test --randomize` | exit 0 |

## Report

What the route does now, each status it can answer, the IDs behind each decision written out in full (`ELYSIA-CORE-03`, never `-03`), the commands you ran with their output, and what you did not verify: the unexpected-error path is rarely exercised, and protocol choices (which status, `Retry-After`) belong to `http-contract`. End the response with this block, every line filled; a line you cannot fill says why.

```
Changed: <each file, and what it does now>
Rules applied: <each ID written in full, e.g. `ELYSIA-CORE-03`, with where it applies>
Statuses: <each route and every status it answers>
Checks run:
  $ bunx tsc --noEmit   -> <"clean", or the errors verbatim>
  $ bun test            -> <the summary line verbatim, e.g. "12 pass, 0 fail">
  $ <the skill's self-check, when it ran> -> <its summary>
Not verified: <what no command proved>
```
