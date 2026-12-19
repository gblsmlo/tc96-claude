---
name: elysia-schema
description: "Declares Elysia request and response schemas (t, Zod, Valibot): coercion by source, response map by status, guard, models, uploads, the 422 body (ELYSIA-TYPE IDs). Routes: elysia-build; client: elysia-eden; spec: elysia-openapi."
tags:
  - skill
  - elysia
  - backend
docs:
  - /websites/elysiajs
  - ../../docs/elysia/elysia-schema-and-validation.md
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

# elysia-schema

One schema declaration in Elysia does four jobs at once: it validates at runtime, types the handler, documents the route in OpenAPI and types the Eden client. A wrong declaration is therefore wrong four times, and most of the ways it goes wrong pass the build: a capitalised header that never matches, a guard silently replaced by the route's schema, a status the client cannot see. This skill decides each declaration on purpose and proves the edge cases with a request.

## References

Never load the routing, lifecycle, Eden or OpenAPI notes to write a schema.

| File | Holds | Read at |
| --- | --- | --- |
| [Schema and validation](../../docs/elysia/elysia-schema-and-validation.md) | coercion, guard, models, response map, the validation error; the body of `ELYSIA-TYPE-01` to `06` and `12` | steps 1 to 4 |
| [Elysia](../../docs/elysia/elysia.md) § 4 (`t` table) | the types Elysia adds to TypeBox (`t.Numeric`, `t.File`, `t.Cookie`, `t.UnionEnum`...) | step 1, only when a type beyond TypeBox is needed |
| Context7, the library in `docs:` (topics `validation`, `typebox`, `standard schema`, `reference model`) | API signatures; the rule and its ID come from the notes above | any step, for a signature |
| [patterns.md](references/patterns.md) | six shapes that passed a test: derived type, coercing query, models and envelope, standalone guard, Zod upload with `fileType`, a central validation handler | steps 1 to 4 |
| [decisions.md](references/decisions.md) | coercion by source, `t` or Zod, guard precedence, what a response schema does, what 422 contains | steps 1 to 4, to decide |
| [antipatterns.md](references/antipatterns.md) | the grid: antipattern, what happens, ID, doc section | step 5 |
| [id-map.md](references/id-map.md) | every `ELYSIA-*` ID and where its body lives | before citing an ID |
| `scripts/self-check.sh` | the AST scan, group `schema`, with a "Manual parsing" section | step 5 |
| project `docs/foundations/` and `docs/stack/` | the rules in force for the prefixes in `rules:`; the plugin note is the fallback | before the first step |

## When this skill stops or hands over

| Case | Do |
| --- | --- |
| A question only ("does `t.Number()` coerce a body?") | Answer from decisions.md with the rule ID. Write nothing. |
| The route, the handler, errors, cookies, tests | `elysia-build`. |
| The client: `treaty`, TanStack Query, typed errors on the frontend | `elysia-eden`. |
| `/openapi`, tags, security, Zod in the spec | `elysia-openapi`. |
| A schema generated from a Drizzle table | No skill: `docs/drizzle/drizzle-zod.md` (`DRZ-ZOD-*`). |
| Writing, fixing or testing the Zod schema itself | `zod-write`. |
| Which status code the protocol calls for | `http-contract`. |
| The project's doc for a prefix in `rules:` has another major version, or lists the rule in `local-changes` | Follow the project and report the difference. |

## Steps

1. **Type each value by where it comes from.**
   - `params`, `query`, `headers` and `cookie` arrive as strings and coerce: `t.Number()` there accepts `"2"`. A JSON `body` does not coerce `t.Number()` (`ELYSIA-TYPE-04`), but `t.Integer()` does, so do not use one as evidence for the other. A `t.Number` nested inside a query `t.Object` does not coerce either (decisions.md).
   - Every value the handler reads from `params`, `query`, `headers` or `cookie` is declared in the schema, with its type, bounds and default (`query: t.Object({ page: t.Number({ minimum: 1, default: 1 }), pageSize: t.Number({ minimum: 1, maximum: 100, default: 20 }) })`), and the handler reads it already typed. A `Number(...)`, `parseInt`, `?? default` or `as string` left in the handler means the schema is not doing its job: remove it.
   - Header names are lowercase in the schema (`ELYSIA-TYPE-03`); `Authorization` never matches.
   - The handler's type comes from the schema; any type needed elsewhere is `typeof Schema.static`, never a hand-written interface (`ELYSIA-TYPE-01`).
   - Use `t` at the HTTP edge (coercion, `t.File`, `t.Cookie`, OpenAPI without setup). Use Zod where the schema is shared with the frontend, and then `fileType()` for uploads (`ELYSIA-TYPE-02`) and `mapJsonSchema` for the spec (`elysia-openapi`).
2. **Declare every status the route can answer.** A route that can answer more than one status declares `response` as a map by status (`ELYSIA-TYPE-06`); otherwise the client sees its errors as `unknown`. Each declared status must really be emitted with `status(code, value)`: a plain `return` goes out as 200 and is validated only against a declared 200. A paginated listing answers an envelope `{ items, total, hasMore }` (`ELYSIA-TYPE-13`). `normalize` is on by default: properties not in the schema are dropped from input and output, which is why a field "disappears" from a response and why mass assignment does not pass. With `normalize: false` they become 422.
3. **Compose without losing a schema.**
   - A flat `.guard({ body })` followed by a route with its own `body` is replaced by the route's. Add `schema: 'standalone'` when both must hold (`ELYSIA-TYPE-05`). The callback form `.guard({ ... }, (app) => ...)` already enforces both.
   - Shared shapes go into `.model({ 'orders.order': ... })` and are referenced by name: one `$ref` in the spec instead of a copy per route. Prefix names by module; a duplicate name throws.
4. **Shape the validation error.** 422 is the default, with no `onError`. A per-field `error: '...'` in the schema replaces the whole 422 body with that bare string, sent as JSON but not valid JSON, so pair field messages with a central `VALIDATION` handler that answers JSON and keeps the input out (patterns.md § 6). With an async Zod refine, `error.all` is empty. In production the detail is trimmed but the body still echoes the raw input in `found`; `allowUnsafeValidationDetails: true` publishes the whole schema shape and is never on in production (`ELYSIA-TYPE-12`). A required `body` on a GET is silently skipped.
5. **Prove it.**

   | Check | How | Passes when |
   | --- | --- | --- |
   | Requests the schema must stop | through `app.handle(new Request('http://localhost/...'))`: the string number in the body, the missing lowercase header, the extra field, the forged upload | each answers the status the schema promises |
   | AST scan | `bash "${CLAUDE_SKILL_DIR}/scripts/self-check.sh" .` | no `high` line; each line of "Manual parsing" removed or justified |
   | Types and tests | `bunx tsc --noEmit`, `bun test` | exit 0 |

## Report

Each schema you declared, the requests you sent with their status, the IDs behind each choice written out in full, and what you did not verify, for instance a client package on a different `elysia` version, which only shows up in Eden (`elysia-eden`). End the response with this block, every line filled; a line you cannot fill says why.

```
Changed: <each file, and what it does now>
Rules applied: <each ID written in full, e.g. `ELYSIA-TYPE-02`, with where it applies>
Declared: <each route, its request sources and every response status>
Manual parsing left: <the "Manual parsing" section of the self-check, pasted: "none", or each line and why it stays>
Checks run:
  $ bunx tsc --noEmit   -> <"clean", or the errors verbatim>
  $ bun test            -> <the summary line verbatim, e.g. "12 pass, 0 fail">
  $ <the skill's self-check, when it ran> -> <its summary>
Not verified: <what no command proved>
```
