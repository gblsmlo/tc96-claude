---
name: zod
description: 'Writes, fixes, tests or reviews Zod 4 schemas for request bodies, query strings, env vars, webhooks and forms, against the ZOD-* rules it holds and the SCH-* rules. Use whenever a change, bug or review is about validating or parsing outside input, even if Zod is not named: a flag read wrong ("false" counts as true), blank text turned into 0, unknown fields accepted, a cross-field error on the wrong field, validation that throws instead of returning issues, a ZodError, raw input in logs, tests for rejected input, or "review these schemas". Not for Zod 3 to 4 upgrades (zod-migrate) or schemas generated from a Drizzle table (drizzle-zod).'
version: 2.1.1
defines: [ZOD-ARCH, ZOD-PARSE, ZOD-SCHEMA, ZOD-REFINE, ZOD-ERROR, ZOD-OBSERVE, ZOD-PERF, ZOD-PATTERN]
rules:
  - SCH@^1
  - TEST@^1
---

# zod

Get Zod right on trust boundaries, in one of two modes. The rules are below, the code that applies them is in [examples](references/examples.md); the API comes from [zod.dev](https://zod.dev).

| Asked to | Mode | Changes files |
| --- | --- | --- |
| write, fix, test a schema or its parse | write | yes |
| review, audit, check | review | no |

## Stops and hand-overs

| Case | Do |
| --- | --- |
| A file on `"zod/v3"` or a 3.x install | write: keep its Zod 3 API; review: judge `SCH-*` only. An upgrade is `zod-migrate`. |
| A schema from `createInsertSchema`, `createSelectSchema`, `createUpdateSchema` | Out of scope: `drizzle-zod`. Hand-written schemas beside it stay in. |
| zod missing, or another version needed | Ask before installing. |
| A shared schema would reject data it accepted | Ask first: list its consumers (`ZOD-ARCH-02`, `SCH-10`). |
| No file in scope imports zod | Say so; stop. |

## Steps

1. **API per file.** The import decides ([Zod](../../docs/stack/typescript/zod.md) § 3); a bare `"zod"` takes the installed major: `node -p "require('zod/package.json').version"`, else the lockfile. A project file with `defines:` for a `ZOD-*` prefix (`grep -rlE "^defines:.*ZOD-" docs`) wins over this skill; say so under `Open`.
2. **Scope.** write: the schema and its callers. review: the files named, else the diff (`git diff --name-only <base>...HEAD`), else the package; keep the files that import zod and their tests. review keeps `git status --short` for step 5.
3. **Apply the rules below.** write: open the section of [examples](references/examples.md) for the boundary (body, env, async check, webhook, tests) and follow its shape; a departure the rules or the project require goes under `Open`. review compares against the same section, and also scans for candidates; a hit is confirmed only by its rule line and reason:
   `grep -nE "reportInput|iss\.input|z\.coerce\.(boolean|number)|z\.json\(|z\.record\(|\.default\(|z\.toJSONSchema\(|throw |\.parse\(" <files>`
4. **Tests.** Each rule a schema states has an accepted case, checked on the parsed output, and a refused case, asserted on `code` and `path` (`SCH-11`, `ZOD-ERROR-04`). write adds the missing ones; review reports them.
5. **Prove it.**

   | Mode | Check | Passes when |
   | --- | --- | --- |
   | write | the changed test files and the tests of what was changed, one by one (`bun test ./<path>.test.ts`, or the project's runner), then `scripts.typecheck`, else `bun check` (`TEST-08`) | exit 0 |
   | review | every finding has `file:line`, the quoted line, an ID | none without them |
   | review | `git status --short` now and at step 2 | the same |

   Cannot run: `Not run`.

## Rules

Each rule: the kind (a project **decision**, or a **trap** that fails silently or only with real data or load), the rule, and why.

### Boundary (`ZOD-ARCH-*`, `ZOD-PARSE-*`)

- **`ZOD-ARCH-01`** decision. `SCH-04` in Zod: derive every variant of a shared schema with `pick`, `omit`, `partial` or `extend`, and every type with `z.infer` or `z.input`; never a second `z.object` of the same shape. Where it lives: `SCH-01`. Why: copies drift and the client sends what the server rejects.
- **`ZOD-ARCH-02`** decision. `SCH-10` in Zod: add a field to a schema in use as `.optional()` or `.default()`; ship a breaking change as a new, versioned schema while the old one keeps parsing. Why: existing producers keep sending yesterday's shape.
- **`ZOD-PARSE-01`** decision. Parse input a caller or another system controls with `.safeParse()` and handle the failure; `.parse()` only where a failure is a bug or must stop the process. Why: `.parse()` turns a 400 into a 500, a crashed worker or a lost message.
- **`ZOD-PARSE-03`** decision. `SCH-03` in Zod: parsed data is `z.infer<typeof S>` (= `z.output`), what callers send is `z.input<typeof S>`; never a hand-written interface. Why: they differ under `.transform()`, `.default()` and `z.coerce`.
- **`ZOD-PARSE-04`** decision. Parse once where data enters and pass the inferred type inward; an inner function never takes `unknown` or `any` to parse again.

### Shape (`ZOD-SCHEMA-*`, `ZOD-REFINE-*`, `ZOD-PATTERN-*`)

- **`ZOD-SCHEMA-01`** decision. Pick each object's unknown-key policy: an input refuses them with `z.strictObject` (`SCH-06`); `z.looseObject` only for a payload stored or forwarded whole; `z.object` (strip) only for data you consume. Why: strip drops a `paid: true` without an error.
- **`ZOD-SCHEMA-03`** trap. On text from env vars, query strings or forms, never `z.coerce.boolean()` or a bare `z.coerce.number()`: `z.stringbool()` for flags; for numbers and dates check the text first, in `.pipe()` stages (`z.string().trim().min(1).pipe(z.coerce.number<string>())`). Why: `"false"` becomes `true`, blank becomes `0`.
- **`ZOD-SCHEMA-05`** trap. Pick `.optional()`, `.nullable()`, `.nullish()`, `.default()`, `.prefault()` or `.catch()` by the inputs accepted and the value yielded: `.default(v)` takes an output value that is not parsed, `.prefault(v)` an input value that is. Why: a wrong pick compiles and yields other data.
- **`ZOD-SCHEMA-06`** trap. A `z.record` with enum or literal keys is exhaustive; `z.partialRecord()` when only some keys come. Why: partial objects fail only when real data arrives.
- **`ZOD-SCHEMA-07`** trap. `JSON.parse` text before validating it with a real schema; `z.json()` never parses a string. Why: a JSON string passes `z.json()` unchanged.
- **`ZOD-REFINE-01`** trap. Never throw inside `.refine()`, `.superRefine()` or `.transform()`, not even from a DB or network call: return falsy or add an issue through `ctx`. Why: the throw escapes `safeParse()` as a 500.
- **`ZOD-REFINE-03`** trap. A rule comparing fields sits on the object that holds them, with `path` set to the field the user must fix. Why: with `path: []` a form shows it nowhere.
- **`ZOD-PATTERN-01`** decision. Brand ids and units that share a primitive and must not be swapped: `.brand<"Name">()`. Why: structural types let an order id pass as a customer id.
- **`ZOD-PATTERN-04`** trap. `z.toJSONSchema` always with `io` and `target` set on purpose. Why: the default describes the output, so a request schema marks defaulted fields required and forbids extra keys.

### Failures (`ZOD-ERROR-*`, `ZOD-OBSERVE-*`)

- **`ZOD-ERROR-03`** trap. Never expose or log the rejected input: `reportInput` off, no `iss.input` in a message, never the whole `ZodError` to the client. Why: bodies carry passwords, tokens and personal data.
- **`ZOD-ERROR-04`** trap. Branch and assert on an issue's `code` and `path`, never its `message`. Why: messages change with a custom `error`, a locale or an upgrade.
- **`ZOD-OBSERVE-01`** decision. Record each failure as data (schema name, correlation id, each issue's `path` and `code`) and count it as a metric; never the values.

### Cost (`ZOD-PERF-*`)

- **`ZOD-PERF-01`** trap. Build each schema and each derived variant once at module scope, never in a handler, a render or a loop. Why: the setup cost is paid per call and shows only under load.
- **`ZOD-PERF-03`** decision. `zod/mini` only under a strict client bundle budget, with `z.config(en())` for a locale. Why: without it every message is "Invalid input"; on the server it buys nothing.

## Report

```text
Zod <write|review>: <scope>: <n> files; api <3|4> per file (<import>, zod <version>)
Changed: <file:line> — <what> (<ID>)                     # write
Findings: <file:line> — <ID> — `<line>` — <what breaks>  # review, SCH-* by severity first
Pass: <file>                                             # review
Checks: <check> → <result>; Not run: <check, why>
Open: <questions; project rules that differ; files for zod-migrate>
```
