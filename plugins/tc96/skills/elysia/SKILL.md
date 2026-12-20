---
name: elysia
description: 'Writes, fixes, tests or reviews an Elysia 1.4 server (routes, handlers, hooks, plugins and their scope, route schemas, errors, cookies, OpenAPI) and its Eden client (treaty calls, error narrowing, the TanStack Query bridge), against the ELYSIA-* rules it holds and the SCH-* rules. Use whenever a change, bug or review touches an Elysia app or an Eden call, even if Elysia is not named: an auth hook that does not protect the app that uses it, an onError that catches nothing, Eden typing a route as any or an error as unknown, data null with no error, a query stuck in success with no data, a header schema that never matches, an OpenAPI spec missing schemas, or "review this API". Not for the schema library itself (zod), the database (Drizzle) or bun test setup (bun-test).'
version: 2.0.0
defines: [ELYSIA-APP, ELYSIA-CORE, ELYSIA-LIFE, ELYSIA-TYPE]
rules:
  - SCH@^1
---

# elysia

Get an Elysia server and its Eden client right, in one of two modes. The
rules are below; the API comes from [elysiajs.com](https://elysiajs.com/); the
setup is in [Elysia](../../docs/stack/typescript/elysia.md) § 4 and
[Eden](../../docs/stack/typescript/eden.md) § 4.
The code that applies the rules is in [examples](references/examples.md).

| Asked to | Mode | Changes files |
| --- | --- | --- |
| write, fix, test a route, plugin, hook, OpenAPI setup or Eden call | write | yes |
| review, audit, check | review | no |

## Stops and hand-overs

| Case | Do |
| --- | --- |
| `elysia` below 1.4, or client and server resolve different versions | write: ask before upgrading; review: report `ELYSIA-TYPE-11` first. |
| The Zod schema a route uses | The route side is here; the schema itself is the skill `zod`. |
| The table, query or migration behind a route | Out of scope: Drizzle. |
| Cache keys, invalidation or Suspense around an Eden call | Out of scope: TanStack Query; the Eden call inside `queryFn` stays here. |
| A plugin or package to install | Ask before installing. |
| No file in scope imports `elysia` or `@elysia/eden` | Say so; stop. |

## Steps

1. **Versions.** Read the installed `elysia` on the server and on each Eden client (`bun pm ls elysia`, else the lockfile). A project file with `defines:` for an `ELYSIA-*` prefix (`grep -rlE "^defines:.*ELYSIA-" docs`) wins over this skill; say so under `Open`.
2. **Scope.** write: the route or plugin, the app chain it joins, its tests and the Eden calls it changes. review: the files named, else the diff (`git diff --name-only <base>...HEAD`), else the package; keep files that import `elysia`, `@elysia/*`, `@elysiajs/*` and their tests. review keeps `git status --short` for step 5.
3. **Apply the rules below.** write opens the section of [examples](references/examples.md) that matches the change and follows its shape; a departure goes under `Open`. review compares the code against that shape and also scans for candidates; a hit is confirmed only by its rule line and reason:
   `grep -nE "set\.status|throw |derive\(|onRequest|\.decorate\(|store\b|cors\(|allowUnsafeValidationDetails|@elysiajs/swagger|process\.env|secrets?:|import \{[^}]*\bApp\b|parseDate|throwHttpError|onResponse|\.data\b|retry" <files>`
4. **Tests.** Each route has a test through `app.handle` with an accepted case and each refusal it declares (a `422` when it has a schema or a path param, a `401` when it is protected); an auth plugin is tested on a route of the app that uses it (`ELYSIA-CORE-09`, `ELYSIA-LIFE-08`). write adds the missing ones; review reports them.
5. **Prove it.**

   | Mode | Check | Passes when |
   | --- | --- | --- |
   | write | `bun test ./<path>.test.ts` for each changed test, then `scripts.typecheck` on server and client, else `bun check` | exit 0 |
   | write | the Eden call site still type checks against the changed route | exit 0 |
   | review | every finding has `file:line`, the quoted line, an ID | none without them |
   | review | `git status --short` now and at step 2 | the same |

   Cannot run: `Not run`.

## Rules

Each rule: the kind (a project **decision**, or a **trap** that fails silently, only with real data or only in production), the rule, and why.

### App (`ELYSIA-APP-*`)

- **`ELYSIA-APP-01`** trap. Build every instance as one unbroken method chain. Why: a route or state added in a separate statement still runs, but the type, and so Eden, never sees it.
- **`ELYSIA-APP-05`** trap. Export the type the client uses from the module where the chain ends: `export type App = typeof app`. Why: a type taken earlier in the chain misses the later routes.
- **`ELYSIA-APP-06`** trap. Code that uses `context.server`, `Bun.*` or an inline value as a route declares Bun as its runtime. Why: none of the three behaves the same on the other adapters.
- **`ELYSIA-APP-07`** decision. New code uses `@elysia/openapi`, never the deprecated `@elysiajs/swagger`.
- **`ELYSIA-APP-08`** decision. A secret (`jwt.secret`, `cookie.secrets`) is loaded at startup, never a literal in the code.
- **`ELYSIA-APP-09`** decision. Application code reads variables through the `env` export of `elysia`, never `process.env` directly.

### Handlers and errors (`ELYSIA-CORE-*`)

- **`ELYSIA-CORE-01`** trap. Register hooks, plugins and `onError` before the routes they must affect. Why: an event applies only to routes registered after it, so a late `onError` catches nothing.
- **`ELYSIA-CORE-02`** decision. A handler is an inline function that destructures the context it uses; never the whole `Context` passed to another layer. A literal value or `file()` in place of a handler stays valid.
- **`ELYSIA-CORE-03`** trap. Return expected errors with `return status(...)`, never `throw`. Why: a thrown status does not reach the Eden type, and only a returned one is checked against the schema.
- **`ELYSIA-CORE-04`** trap. With a `response` schema, set the status through `status(code, value)`, never `set.status`. Why: only `status()` is checked against the schema.
- **`ELYSIA-CORE-05`** decision. A session cookie is signed (`secrets` and `sign`) and `httpOnly`.
- **`ELYSIA-CORE-06`** trap. Never change `set.headers` after the first `yield` of a generator handler. Why: the change is dropped without a word.
- **`ELYSIA-CORE-07`** trap. `onError` never returns the `message` of an `UNKNOWN` error; log it and answer generically. Why: it publishes internals.
- **`ELYSIA-CORE-08`** decision. Register a recurring domain error in `.error({...})`, for its own `code` and narrowing in `onError`.
- **`ELYSIA-CORE-09`** decision. Route tests call `app.handle` (or `app.fetch`); never a listening server over the network.
- **`ELYSIA-CORE-10`** trap. With an async plugin or a lazy `import()`, await `app.modules` before asserting. Why: otherwise the routes are not registered yet.

### Lifecycle and plugins (`ELYSIA-LIFE-*`)

- **`ELYSIA-LIFE-01`** trap. A plugin hook meant for whoever uses the plugin declares its scope (`{ as: 'scoped' }`, `guard({ as })` or `.as()`). Why: the `local` default stays inside the plugin, so the consuming app stays open, with no error.
- **`ELYSIA-LIFE-02`** trap. An authentication or authorization decision uses `resolve` or `macro.resolve`, never `derive`. Why: `derive` runs before validation.
- **`ELYSIA-LIFE-03`** trap. A plugin used by more than one instance declares `name`. Why: without it its lifecycle runs once per use.
- **`ELYSIA-LIFE-04`** trap. Never put logic that needs `body`, `query`, `params`, `headers` or `cookie` in `onRequest`; headers there come from `request.headers`. Why: its context does not have them yet.
- **`ELYSIA-LIFE-05`** trap. Never mutate a `decorate` value: mutable state goes in `state`, a per-request value in `resolve`. Why: `decorate` is shared across requests, so a change leaks from one user to the next.
- **`ELYSIA-LIFE-06`** trap. Never destructure a `store` primitive in a handler that also writes it. Why: the destructured value is a snapshot and misses the write.
- **`ELYSIA-LIFE-07`** decision. A new plugin is a `new Elysia()` instance, not an `(app) => app` callback.
- **`ELYSIA-LIFE-08`** decision. An auth plugin proves in a test that a route of the consuming app is refused without credentials.
- **`ELYSIA-LIFE-09`** decision. A hook for the whole tree (tracing, logging, CORS) is `global`, not a chain of `as('scoped')`.
- **`ELYSIA-LIFE-10`** trap. A macro signals failure with `return status(...)`, never `throw`. Why: a throw becomes a 500 and loses the type for Eden and OpenAPI.
- **`ELYSIA-LIFE-11`** decision. In an app traced with OpenTelemetry, hooks are named functions. Why: an anonymous arrow makes an `anonymous` span.
- **`ELYSIA-LIFE-12`** trap. `cors()` on an authenticated API never keeps the default `origin` (`*`). Why: with `credentials: true` it opens the API to any site.

### Schemas and OpenAPI (`ELYSIA-TYPE-*`)

- **`ELYSIA-TYPE-01`** decision. `SCH-03` in Elysia: the type of a validated payload derives from its schema (`typeof S.static`), never a hand-written type.
- **`ELYSIA-TYPE-02`** trap. Validate an upload with `fileType()`. Why: other validators trust the `content-type` the client declares.
- **`ELYSIA-TYPE-03`** trap. Declare `headers` schema names in lowercase. Why: Elysia lowercases headers, so a capitalized name never matches.
- **`ELYSIA-TYPE-04`** decision. Never rely on coercion for a number in a `body`: only `params`, `query`, `headers` and `cookie` convert text to numbers, and JSON already carries numbers.
- **`ELYSIA-TYPE-05`** trap. A `guard` schema that must add to the route's declares `schema: 'standalone'`. Why: the default `override` replaces the guard's schema with the route's.
- **`ELYSIA-TYPE-06`** trap. A route that answers more than one status declares `response` as a map by status. Why: otherwise the error reaches Eden as `unknown`.
- **`ELYSIA-TYPE-07`** trap. A schema library without Standard JSON Schema (Zod 3, Valibot, Effect) needs `mapJsonSchema` on the OpenAPI plugin; with Zod 4, never `mapJsonSchema: { zod: z.toJSONSchema }` without `io: 'input'`. Why: otherwise its schemas are missing from the spec, or describe the output.
- **`ELYSIA-TYPE-12`** trap. `allowUnsafeValidationDetails: true` is never on in production. Why: it is global and publishes the schema's shape in every 422.
- **`ELYSIA-TYPE-13`** decision. A paginated list declares in `response` an envelope with `items`, `total` and `hasMore`, never the raw array. Why: the client's next-page control needs them.
- **`ELYSIA-TYPE-18`** trap. A spec that feeds a code generator sets a unique `detail.operationId` on every route. Why: generated ids collide.
- **`ELYSIA-TYPE-19`** decision. The OpenAPI plugin is disabled (`enabled`) or guarded on its prefix where the API's shape must not be public: it has no auth of its own.
- **`ELYSIA-TYPE-20`** decision. A route behind an auth hook declares `security` naming a scheme of `components.securitySchemes`; a public route in a protected document declares `security: []`.

### Eden client (`ELYSIA-TYPE-*`)

- **`ELYSIA-TYPE-08`** trap. Check `error` before using `data`. Why: `data` is `null` for any status of 300 or more.
- **`ELYSIA-TYPE-09`** trap. A `queryFn` or `mutationFn` that calls Eden throws on `error`, or the client sets `throwHttpError: true`. Why: otherwise the query is `success` with `null` data.
- **`ELYSIA-TYPE-10`** trap. A client that feeds the TanStack Query cache sets `parseDate: false`. Why: `Date` objects break structural sharing.
- **`ELYSIA-TYPE-11`** trap. Client and server resolve the same `elysia` version, with `"strict": true` and TypeScript 5.0 or later on both. Why: otherwise Eden degrades to `any` without an error.
- **`ELYSIA-TYPE-14`** trap. The client imports the app type with `import type`, never a value import. Why: a value import bundles the server into the client.
- **`ELYSIA-TYPE-15`** trap. Handle an Eden error by narrowing on `error.status` (with a `422` branch when the route has a schema or a path param) and reading `error.value`; never `instanceof` or `error.message`. Why: `message` is `"[object Object]"`.
- **`ELYSIA-TYPE-16`** trap. A query that throws Eden errors retries only server errors (`error.status >= 500`). Why: thrown 4xx are retried by default.
- **`ELYSIA-TYPE-17`** trap. An `onResponse` on the Treaty config that only observes returns `undefined`. Why: any other return replaces `data` and skips the error check.

## Report

```text
elysia <write|review>: <scope>: <n> files; elysia <server version> / <client version>
Changed: <file:line> — <what> (<ID>)                     # write
Findings: <file:line> — <ID> — `<line>` — <what breaks>  # review, security and silent failures first
Pass: <file>                                             # review
Checks: <command> → <result>; Not run: <check, why>
Open: <questions; project rules that differ; files for zod or Drizzle>
```
