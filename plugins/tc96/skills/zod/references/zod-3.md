---
description: How each Zod 3 API maps to Zod 4, what changes at runtime, the migration order and the rules with no Zod 3 form.
docs:
  - https://zod.dev/v4/changelog
  - https://zod.dev/v4/versioning
  - https://zod.dev/library-authors
  - https://zod.dev/error-customization
  - https://zod.dev/error-formatting
---

# Working with Zod 3 code

Scope: how each Zod 3 API maps to Zod 4, which runtime results and messages change, the order to migrate a codebase or one file, and how to apply the rules that have no Zod 3 form.

Which API a file uses: `project.md § 1`.

## Zod 3 form to Zod 4 form

One row per API. Where a rule file holds the Bad/Good examples, the last column names it; open it before rewriting the code.

| Topic | Zod 3 (`"zod/v3"`) | Zod 4 (`"zod"`) | Rule |
| --- | --- | --- | --- |
| String formats | `z.string().email()`, `.uuid()`, `.url()`, `.datetime()` | `z.email()`, `z.uuid()`, `z.url()`, `z.iso.datetime()` (method forms deprecated) | `rules/migrate-string-formats.md` |
| IP / CIDR | `z.string().ip()`, `.cidr()` | `z.ipv4()`, `z.ipv6()`, `z.cidrv4()`, `z.cidrv6()` | `rules/migrate-string-formats.md` |
| TS enums | `z.nativeEnum(Role)` | `z.enum(Role)` (`nativeEnum` deprecated) | `rules/migrate-enum.md` |
| Enum accessors | `Schema.Enum.X`, `Schema.Values.X` | `Schema.enum.X` only | `rules/migrate-enum.md` |
| Custom message | `{ message: "..." }` | `{ error: "..." }` (`message` still accepted) | `rules/migrate-error-param.md` |
| Missing vs wrong type | `{ required_error, invalid_type_error }` | `{ error: (iss) => iss.input === undefined ? ... : ... }` | `rules/migrate-error-param.md` |
| Error map on a schema | `{ errorMap: (issue, ctx) => ({ message }) }` | `{ error: (iss) => string \| undefined }` | `rules/migrate-error-param.md` |
| Error shaping | `err.format()`, `err.flatten()` | `z.treeifyError(err)`, `z.flattenError(err)`, `z.prettifyError(err)`; the tree uses `errors` / `properties` / `items` where Zod 3 used `_errors` keys | `rules/error-formatting.md` |
| Issue list | `err.errors` or `err.issues` | `err.issues` only | `rules/migrate-object-api.md` |
| Merge objects | `A.merge(B)` | `A.extend(B.shape)` or `z.object({ ...A.shape, ...B.shape })` | `rules/migrate-object-api.md` |
| Unknown keys | `.strict()`, `.passthrough()` | `z.strictObject()`, `z.looseObject()` (`.strict()` still works; `.passthrough()` deprecated) | `rules/migrate-object-api.md` |
| Deep partial | `.deepPartial()` | method removed; `z.deepPartial(schema)` from 4.5 | `rules/migrate-object-api.md` |
| Functions | `z.function().args(a).returns(b)` | `z.function({ input: [a], output: b })`, `.implementAsync()` for async | `rules/migrate-function.md` |
| Records | `z.record(z.number())` | `z.record(z.string(), z.number())` | `rules/schema-record-keys.md` |
| Enum-keyed record | keys optional | keys required; `z.partialRecord()` for optional | `rules/schema-record-keys.md` |
| String to boolean | none; usually `z.enum(["true", "false"]).transform((v) => v === "true")` | `z.stringbool()` (`undefined` on the `"zod/v3"` export, checked at runtime) | `rules/schema-coercion-pitfalls.md` |
| Custom issue code | `z.ZodIssueCode.custom` in `ctx.addIssue` | the string `"custom"` (the enum is kept but deprecated) | `rules/error-branch-on-code.md` |
| Enum / literal issue | `invalid_enum_value`, `invalid_literal` | `invalid_value` | `rules/error-branch-on-code.md` |
| Non-finite number | `not_finite` | `invalid_type` | none |

## Same input, different result

These changes compile unchanged and only show up as different data. The rule file in the last column holds the Zod 3 and Zod 4 results, run on 4.6.7, and the fix; open it before changing the code.

| Change | Rule |
| --- | --- |
| `z.number()` rejects `Infinity` | `rules/migrate-silent-changes.md` |
| `z.number().int()` rejects integers above `Number.MAX_SAFE_INTEGER` | `rules/migrate-silent-changes.md` |
| `.default(v).optional()` fills a missing key | `rules/migrate-silent-changes.md` |
| `.default(v)` no longer parses `v` | `rules/migrate-silent-changes.md` |
| a missing `z.unknown()` key fails (from 4.4) | `rules/migrate-silent-changes.md` |
| `z.uuid()` rejects wrong variant bits | `rules/migrate-string-formats.md` |
| `z.record(enumSchema, ...)` requires every enum key | `rules/schema-record-keys.md` |

Default messages also changed (run on `"zod/v3"` and `"zod"` 4.6.7):

| Case | Zod 3 message | Zod 4 message |
| --- | --- | --- |
| missing required key | `Required` | `Invalid input: expected string, received undefined` |
| wrong type | `Expected string, received number` | `Invalid input: expected string, received number` |
| `z.string().min(3)` | `String must contain at least 3 character(s)` | `Too small: expected string to have >=3 characters` |
| strict object, extra key `b` | `Unrecognized key(s) in object: 'b'` | `Unrecognized key: "b"` |

Code and tests that compare message text break on upgrade. The rule is `rules/error-branch-on-code.md`; the test patterns are in `testing-schemas.md § Asserting on issues`.

## Migrating file by file

Zod 3.25 ships both versions in one package, so a codebase can move in small steps. Work in this order:

| Order | Action | Effect |
| --- | --- | --- |
| 1 | After the person's yes (`project.md § 4`), install `zod@^3.25` | nothing changes; `"zod"` is still Zod 3 |
| 2 | Rewrite every `from "zod"` to `from "zod/v3"` | each file now names its version explicitly |
| 3 | Pick a leaf module (schemas imported by others, importing none) and switch it to `"zod/v4"` | fix the compile errors with § Zod 3 form to Zod 4 form |
| 4 | Run that module's tests; fix the changes in § Same input, different result | defaults, number limits, uuid, messages |
| 5 | Move outward to modules that compose the converted schemas | Zod 3 and Zod 4 schemas cannot be mixed in one schema |
| 6 | When no file imports `"zod/v3"`, and after the person's yes (`project.md § 4`), install `zod@^4` | `"zod/v4"` keeps working |
| 7 | Optionally rewrite `"zod/v4"` to `"zod"` | cosmetic |

Order matters at row 5: a Zod 4 `z.object` that embeds a schema still built with `"zod/v3"` throws "expected a Zod schema" when parsed (confirmed).

### One file

When the task upgrades only one file, apply these steps to it and leave the rest of the codebase on Zod 3:

| Step | Do |
| --- | --- |
| 1 | Read the installed zod (`project.md § 1`). On 3.25.x, switch the file's import to `"zod/v4"`; on 4.x, to `"zod"`. On 3.24 or older there is no Zod 4 entry: ask the yes of `project.md § 4` to upgrade first. |
| 2 | Apply the `migrate-` rules and § Zod 3 form to Zod 4 form to that file until it compiles. |
| 3 | Check every schema the file embeds or is embedded in: it must be a Zod 4 schema too. A Zod 4 schema inside a Zod 3 one, or the reverse, throws at parse time. When a Zod 3 file composes this file's schemas, stop and ask as `project.md § 4` says (row "Upgrade a Zod 3 file that composes a schema being upgraded"). |
| 4 | Run the file's tests and fix the changes in § Same input, different result. |

Libraries that accept user schemas and want both versions declare this peer range and import types from the permanent subpaths, not from `"zod"`:

```json
{ "peerDependencies": { "zod": "^3.25.0 || ^4.0.0" } }
```

```ts
import type * as z3 from "zod/v3";
import type * as z4 from "zod/v4/core";

type AnySchema = z3.ZodTypeAny | z4.$ZodType;
```

A library that needs only Zod 4 declares `"zod": "^4.0.0"`.

## Rules with no Zod 3 form

In a file on api 3 (`project.md § 1`), apply each rule below the Zod 3 way. "Needs Zod 4": write no fix in that file and list the rule ID under `Open` in the report (`project.md § 3`). Every other rule's Good form holds in Zod 3 once each API is swapped per § Zod 3 form to Zod 4 form (`z.email()` → `z.string().email()`, `error:` → `message:`). The `migrate-` rules are the move itself: in a Zod 3 file their Bad form is correct. Each Zod 3 way below compiles with `import { z } from "zod/v3"`.

| Rule | Zod 4-only API | Zod 3 way |
| --- | --- | --- |
| ZOD-SCHEMA-01 (`rules/schema-unknown-keys.md`) | `z.strictObject`, `z.looseObject` | `z.object({ ... }).strict()`, `.passthrough()` |
| ZOD-SCHEMA-03 (`rules/schema-coercion-pitfalls.md`) | `z.stringbool()`, `z.coerce.number<string>()` | `z.enum(["true", "false"]).transform((v) => v === "true")`; `z.string().trim().min(1).pipe(z.coerce.number().int())` |
| ZOD-SCHEMA-04 (`rules/schema-recursive-getters.md`) | getter keys | `z.lazy` with a written type: `const Category: z.ZodType<Category> = z.object({ name: z.string(), children: z.lazy(() => z.array(Category)) })` |
| ZOD-SCHEMA-05 (`rules/schema-optional-default.md`) | `.prefault(v)` | `.default(v)`: Zod 3 parses `v` |
| ZOD-SCHEMA-06 (`rules/schema-record-keys.md`) | `z.partialRecord()` | `z.record(Locale, z.string())`: Zod 3 already makes enum keys optional |
| ZOD-SCHEMA-07 (`rules/schema-json-text.md`) | `z.codec` | one way only: `z.string().transform((text, ctx): unknown => { ... JSON.parse ... ctx.addIssue({ code: z.ZodIssueCode.custom, message }); return z.NEVER; }).pipe(schema)`; write back with `JSON.stringify` |
| ZOD-PATTERN-02 (`rules/pattern-codec.md`) | `z.codec`, `.encode()`, `.decode()` | decode with `.transform`, encode with a plain function beside it: `z.string().datetime().transform((s) => new Date(s))` and `(d: Date) => d.toISOString()` |
| ZOD-PATTERN-04 (`rules/pattern-json-schema.md`) | `z.toJSONSchema()` | needs Zod 4 |
| ZOD-REFINE-02 (`rules/refine-choose-tool.md`) | `.overwrite(fn)` | `.trim()`, `.toLowerCase()`, `.toUpperCase()` where they fit; else `.transform(fn).pipe(z.string().min(3))` |
| ZOD-REFINE-03 (`rules/refine-cross-field.md`) | the `when` option | needs Zod 4; the Good form holds with `.refine(fn, { message, path })` |
| ZOD-REFINE-04 (`rules/refine-abort.md`) | `abort: true` on a check | move the check into `.superRefine((s, ctx) => { if (!re.test(s)) ctx.addIssue({ code: z.ZodIssueCode.custom, message, fatal: true }); })`; later refinements are skipped |
| ZOD-ERROR-01 (`rules/error-custom-messages.md`) | the `error` param, `z.int()` | `{ message }`, `{ required_error, invalid_type_error }`, `{ errorMap: (iss, ctx) => ({ message: ... ?? ctx.defaultError }) }`; `z.number().int()` |
| ZOD-ERROR-02 (`rules/error-formatting.md`); also the Good forms of ZOD-PARSE-01 and ZOD-PARSE-04 | `z.flattenError`, `z.treeifyError`, `z.prettifyError` | `err.flatten()`, `err.format()` (keys `_errors`); for a pretty string, one line per issue with `issue.path.join(".")` and `issue.message` |
| ZOD-ERROR-03 (`rules/error-no-raw-input.md`) | `z.core.toDotPath`, `reportInput` | `issue.path.join(".")`. Still map issues to path and message: Zod 3's `invalid_enum_value` and `invalid_literal` carry the input in `received`, and the enum message quotes it |
| ZOD-ERROR-04 (`rules/error-branch-on-code.md`) | the Zod 4 codes | Zod 3 codes: `invalid_string` with `validation` (`"url"`, `"email"`), `invalid_enum_value`, `invalid_literal`; branch on code and path the same way |
| ZOD-ERROR-05 (`rules/error-localization.md`) | `z.locales`, `z.config` | `z.setErrorMap((iss, ctx) => ({ message: ... ?? ctx.defaultError }))` with the project's own texts; Zod 3 ships no locales |
| ZOD-OBSERVE-01 (`rules/observe-structured-failures.md`) | `z.ZodSafeParseResult` | `z.SafeParseReturnType<z.input<S>, z.output<S>>` with `S extends z.ZodTypeAny` |
| ZOD-PERF-03 (`rules/perf-zod-mini.md`) | `"zod/mini"` | needs Zod 4 |
| ZOD-PERF-04 (`rules/perf-compile.md`) | `z.compile()` | needs Zod 4 (4.5 or later) |

The test patterns in `testing-schemas.md` hold in Zod 3 with the API swapped per this file.
