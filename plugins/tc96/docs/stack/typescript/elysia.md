---
title: Elysia
kind: guide
description: "What Elysia is, what it owns in a project, how it is set up, which packages are current and where its API and its rules are. Read before adding Elysia to a project or choosing its plugins; the rules themselves are in the skill elysia."
version: 2.0.0
origin: tc96-claude
local-changes: []
aliases:
  - "@elysia/openapi"
  - "@elysiajs/*"
docs: https://elysiajs.com/
mcp: none
---

# Elysia

## Contents

1. Definition
2. Responsibility
3. Version line
4. Setup
5. Where to look up the API
6. Where the rules are
7. Removed rules
8. Sources

## 1. Definition

Elysia is a TypeScript HTTP framework built for Bun. One schema per route
validates the request, coerces params, types the handler, feeds the OpenAPI
document and types the Eden client ([Eden](eden.md)). Its types travel through
method chaining: each call returns a new instance type.

## 2. Responsibility

What Elysia owns in a project:

- The HTTP routes, their handlers and the response by status.
- The lifecycle around them: hooks, plugins and their scope, errors.
- The route schemas (TypeBox `t`, or a Standard Schema library such as Zod)
  and the validation error they return.
- The OpenAPI document, through `@elysia/openapi`.

What Elysia does not own:

- Which schemas exist and where they live: [Schema
  First](../../foundations/schema-first.md).
- The client that calls the routes: Eden ([Eden](eden.md)).
- The runtime, the package manager and the test runner: Bun
  ([Bun](bun.md)).
- Database access: Drizzle ([Drizzle](drizzle.md)).

## 3. Version line

The rules are written for Elysia 1.4 (checked on `elysia` 1.4.29,
`@elysia/openapi` 1.4.15, 2026-08-15).

- The current name of the typed response is `status`; `error` no longer
  exists on the context or as an export.
- Official plugins are published under `@elysia/*` and, older, under
  `@elysiajs/*`; the docs use `@elysia/*`, which is ahead in version.
- `@elysiajs/swagger` is deprecated; the docs point to `@elysia/openapi`
  (`ELYSIA-APP-07`).
- Bun is the primary runtime. Node (`@elysia/node`), Deno
  (`Deno.serve(app.fetch)`) and Cloudflare Worker (experimental) are
  adapters with declared limits; `context.server` exists only on Bun.

## 4. Setup

- `bun add elysia`, and the plugins the app uses from `@elysia/*`
  (`@elysia/openapi`, `@elysia/cors`, `@elysia/jwt`, `@elysia/opentelemetry`).
- `tsconfig.json` has `"strict": true`, TypeScript 5.0 or later, on the
  server and on every Eden client (`ELYSIA-TYPE-11`).
- The app is one method chain that ends in the exported type:

  ```ts
  export const app = new Elysia()
    .use(openapi())
    .get('/health', () => 'ok')

  export type App = typeof app
  ```

- Tests call `app.handle(new Request(...))`; no server listens
  (`ELYSIA-CORE-09`).

## 5. Where to look up the API

- The official docs: [elysiajs.com](https://elysiajs.com/); the core pages:
  [handler](https://elysiajs.com/essential/handler.html),
  [plugin](https://elysiajs.com/essential/plugin.html),
  [validation](https://elysiajs.com/essential/validation.html),
  [OpenAPI](https://elysiajs.com/patterns/openapi.html).
- When the docs and the installed package disagree, the package's `.d.ts`
  files decide; some doc examples still use the removed `error`.

Elysia has no MCP server of its own configured in this plugin (`mcp: none`).

## 6. Where the rules are

`ELYSIA-APP-*`, `ELYSIA-CORE-*`, `ELYSIA-LIFE-*`, `ELYSIA-TYPE-*`: the skill
`elysia`, which writes and reviews routes, plugins, schemas, the OpenAPI
setup and the Eden client.

## 7. Removed rules

Removed in 2.0.0: their mistakes fail loudly and the docs teach them, or
another rule covers them.

- `ELYSIA-APP-02` `status` instead of `error`: `error` no longer compiles on
  1.4.
- `ELYSIA-APP-03` Inline handlers that destructure the context: folded into
  `ELYSIA-CORE-02`.
- `ELYSIA-APP-04` `strict: true` and TypeScript 5.0 on both sides: folded
  into `ELYSIA-TYPE-11`.

## 8. Sources

- [Elysia docs](https://elysiajs.com/)
- [Plugin](https://elysiajs.com/essential/plugin.html)
- [OpenAPI](https://elysiajs.com/patterns/openapi.html)
