---
name: elysia-openapi
description: "Makes an Elysia API's OpenAPI spec match what the server answers: plugin, detail, models, every status, security, operationId, docs exposure, spec test (ELYSIA-TYPE IDs). Schemas are elysia-schema; the TypeScript client is elysia-eden."
tags:
  - skill
  - elysia
  - backend
  - openapi
docs:
  - /websites/elysiajs
  - ../../docs/elysia/elysia-openapi.md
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

# elysia-openapi

`@elysia/openapi` builds the spec from what routes declare, so the spec is exactly as honest as the declarations. The usual gaps are invisible in the rendered page: a 404 the handler returns but the map omits, the 422 Elysia sends on its own, generated `operationId`s that collide in a code generator, protected routes described as public, and docs served to the internet by default. This skill closes those gaps and keeps them closed with a test over `/openapi/json`.

## References

Never load the routing, lifecycle or Eden notes to document an API.

| File | Holds | Read at |
| --- | --- | --- |
| [OpenAPI](../../docs/elysia/elysia-openapi.md) | options, what reaches the spec, `detail` merging, ids, security, Zod, exposure; the body of `ELYSIA-TYPE-07`, `-18`, `-19`, `-20` | steps 1 to 5 |
| [Schema and validation](../../docs/elysia/elysia-schema-and-validation.md) §§ 4, 5 | models and the `response` map | step 2, only when routes need models or a map they do not have yet |
| Context7, the library in `docs:` (topics `openapi plugin`, `openapi patterns`, `fromTypes`, `detail`) | API signatures; the rule and its ID come from the notes above | any step, for a signature |
| [patterns.md](references/patterns.md) | shapes that passed a test: plugin setup, models, a module with default `detail`, explicit ids, public routes, docs behind a token, the spec test | steps 1 to 5 |
| [antipatterns.md](references/antipatterns.md) | the grid: antipattern, what happens, ID, doc section | step 5 |
| [id-map.md](references/id-map.md) | every `ELYSIA-*` ID and where its body lives | before citing an ID |
| `scripts/self-check.sh` | the AST scan (groups `openapi` and `schema`) | step 5 |
| `scripts/spec-lint.mjs` | reads a spec JSON and lists operations without `operationId`, duplicates, missing summary, tags, responses or security | step 5 |
| project `docs/foundations/` and `docs/stack/` | the rules in force for the prefixes in `rules:`; the plugin note is the fallback | before the first step |

## When this skill stops or hands over

| Case | Do |
| --- | --- |
| A question only ("is the 422 in the spec?") | Answer from the OpenAPI note § 2 with the rule ID. Write nothing. |
| `body`, `query`, `response` schemas, coercion, models | `elysia-schema`. |
| A TypeScript frontend calling the API | `elysia-eden`; it needs no spec. |
| The auth plugin that `security` documents | `elysia-build`. |
| Which status or header the protocol requires | `http-contract`. |
| The project's doc for a prefix in `rules:` has another major version, or lists the rule in `local-changes` | Follow the project and report the difference. |

## Steps

1. **Mount it once, and decide exposure.** Use `@elysia/openapi`, never `@elysiajs/swagger` (`ELYSIA-APP-07`). Configure `documentation` (`info`, `tags`, `components.securitySchemes`) once at the root. The plugin has no auth: gate it with `enabled` failing closed (`env.EXPOSE_DOCS === 'true'`, not `NODE_ENV !== 'production'`, which serves the docs wherever the variable is unset), or guard its prefix with an `onRequest` (`ELYSIA-TYPE-19`).
2. **Declare and emit every status.** The spec lists only the statuses in a route's `response` map, and no 422 unless declared, although Elysia sends 422 for invalid input. A route with no map has no `responses` at all. Declare every status the route can answer, including the 401 a hook returns and the 422 (`ELYSIA-TYPE-06`); emit each with `status(code, ...)`, because a raw `return` goes out as 200 (`ELYSIA-CORE-04`). Shared shapes are models (`Order`, `ApiError`), which land in `components.schemas`.
3. **Put `detail` defaults on the module, specifics on the route.**
   - `new Elysia({ prefix: '/orders', detail: { tags: ['orders'], security: [{ bearerAuth: [] }] } })` is a default every route inherits, and a route's own keys win.
   - A callback guard's `detail` (`.guard({ detail }, (app) => ...)`) is the opposite: it overwrites the route's keys. Keep `detail` off callback guards whose routes have their own.
   - Each route has a `summary` and, when a generator reads the spec, an explicit unique `operationId` (`ELYSIA-TYPE-18`; generated ids collide).
   - Protected routes carry `security`; public ones inside a protected document carry `security: []` (`ELYSIA-TYPE-20`).
   - In a prefixed module the collection route is `''`, not `'/'`, or it is documented with a trailing slash.
4. **Match the schema library.** `t` and Zod 4 need nothing: Zod 4 is read through Standard JSON Schema, with the input view for requests. Do not pass `mapJsonSchema: { zod: z.toJSONSchema }` with Zod 4: it documents request bodies in the output view (defaults required). Zod 3, Valibot and Effect need `mapJsonSchema` for the vendor, and the result checked (`ELYSIA-TYPE-07`). `fromTypes()` works only with `tsc` on `PATH`; prefer declaring `response`. `withHeaders` documents headers, it does not set them.
5. **Prove it.**

   | Check | How | Passes when |
   | --- | --- | --- |
   | Spec test | fetch `/openapi/json` through `app.handle(new Request('http://localhost/openapi/json'))` and assert what consumers rely on (patterns.md § 6); a one-label host answers 404 | the test passes |
   | Spec lint | save the spec (`bun -e "import { app } from './src/app'; const r = await app.handle(new Request('http://localhost/openapi/json')); await Bun.write('openapi.json', await r.text())"`, adapting the import), then `node ${CLAUDE_SKILL_DIR}/scripts/spec-lint.mjs openapi.json` | no operation without `operationId`, no duplicate, no missing summary, tags, responses or security |
   | AST scan | `bash "${CLAUDE_SKILL_DIR}/scripts/self-check.sh" .` | no `high` line; each `candidate` read |
   | Types and tests | `bunx tsc --noEmit`, `bun test` | exit 0 |

## Report

What the spec now documents, the lint output before and after, the exposure decision per environment, the IDs behind each change written out in full, and what you did not verify: a code generator's own quirks, or statuses produced by middleware the routes do not declare. End the response with this block, every line filled; a line you cannot fill says why.

```
Changed: <each file, and what it does now>
Rules applied: <each ID written in full, e.g. `ELYSIA-TYPE-06`, with where it applies>
Spec check: <the test or linter over /openapi/json, and its result>
Checks run:
  $ bunx tsc --noEmit   -> <"clean", or the errors verbatim>
  $ bun test            -> <the summary line verbatim, e.g. "12 pass, 0 fail">
  $ <the skill's self-check, when it ran> -> <its summary>
Not verified: <what no command proved>
```
