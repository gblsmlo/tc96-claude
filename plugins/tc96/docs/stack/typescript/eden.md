---
title: Eden
kind: guide
description: "What Eden is, what it owns in a project, which form to use (treaty or edenFetch), how it is set up and where its API and its rules are. Read before adding an Eden client or when it types a route as any; the rules themselves are in the skill elysia."
version: 1.0.0
origin: tc96-claude
local-changes: []
aliases:
  - "@elysia/eden"
  - treaty
  - edenFetch
docs: https://elysiajs.com/eden/overview.html
mcp: none
---

# Eden

## Contents

1. Definition
2. Responsibility
3. Version line
4. Setup
5. Where to look up the API
6. Where the rules are
7. Sources

## 1. Definition

Eden is the typed client of an Elysia server ([Elysia](elysia.md)). It takes
the server's app type, `typeof app`, and gives every route, body, query and
declared response status as a typed call, with no code generation. Only the
type crosses to the client; no server code does.

## 2. Responsibility

What Eden owns in a project:

- Calling the Elysia routes from a TypeScript client in the same repository
  or workspace.
- The `{ data, error }` result of each call, narrowed by status.

What Eden does not own:

- The routes and their schemas: Elysia.
- Caching, retries and refetching: TanStack Query, which calls Eden in its
  `queryFn` and `mutationFn`.
- A client outside the repository or in another language: it uses the
  OpenAPI document instead.

## 3. Version line

The rules are written for Eden 1.4 (checked on `@elysia/eden` 1.4.10,
2026-08-15). Client and server resolve the same `elysia` version
(`ELYSIA-TYPE-11`).

| Form | Use |
| --- | --- |
| `treaty` | the default |
| `edenFetch` | one client consuming more than about 500 routes: cheaper for the compiler |
| `edenTreaty` | legacy; not in new code |

## 4. Setup

- `bun add @elysia/eden` in the client package, which resolves the same
  `elysia` as the server.
- `tsconfig.json` with `"strict": true` and TypeScript 5.0 or later
  (`ELYSIA-TYPE-11`).
- One client per app, built once:

  ```ts
  import { treaty } from '@elysia/eden'
  import type { App } from '@acme/server'   // ELYSIA-TYPE-14

  export const api = treaty<App>(import.meta.env.VITE_API_URL, {
    parseDate: false,                       // ELYSIA-TYPE-10
  })
  ```

- In a server-side test, `treaty(app)` calls the instance with no network.

## 5. Where to look up the API

- The official docs: [Eden overview](https://elysiajs.com/eden/overview.html),
  with Treaty and Fetch in its menu.

Eden has no MCP server of its own configured in this plugin (`mcp: none`).

## 6. Where the rules are

The client rules are `ELYSIA-TYPE-*` in the skill `elysia`, which owns the
server and the client together: `ELYSIA-TYPE-08` to `ELYSIA-TYPE-11` and
`ELYSIA-TYPE-14` to `ELYSIA-TYPE-17`.

## 7. Sources

- [Eden overview](https://elysiajs.com/eden/overview.html)
