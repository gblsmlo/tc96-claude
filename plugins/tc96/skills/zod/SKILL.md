---
name: zod
description: Writes, fixes, tests and migrates Zod schemas (Zod 4, and Zod 3 through zod/v3) with Bad/Good rules checked on zod 4.6.7. Not for a verdict on existing code (zod-review), Drizzle table schemas (drizzle-zod) or Elysia routes (elysia-schema).
tags:
  - skill
  - zod
  - validation
  - typescript
rules:
  - SCH@^1
---

# zod

Write or change the Zod schemas of one task — a request body, a query
string, env vars, a form, a webhook, an external response — in the API the
file is on, apply the rule each situation needs, prove the change with the
project's type check and tests, and report with the rule IDs.

## References

Read the section a step names, whole, when the step is reached. Each rule
file in `references/rules/` has a front matter `since:`, the first zod
version where its Good form works, and `docs:`, the documentation page behind it.

| File | Holds | Read at |
| --- | --- | --- |
| [project.md](references/project.md) | which Zod a file uses, the project's checks, the report, what needs the person's yes | step 1 (§§ 1-2), step 4 (§ 4), step 5 (§ 2), § Report (§ 3) |
| `references/rules/` | one rule per file: reason, Bad, Good, notes; the index is step 3 | step 3 |
| [api-schemas.md](references/api-schemas.md) | primitives, string formats, numbers, special schemas, with the version each arrived in | step 4, for a name or a version |
| [api-objects.md](references/api-objects.md) | import paths, objects, collections, enums, unions, modifiers, parse methods, type helpers | step 4, for a name or a version |
| [errors.md](references/errors.md) | ZodError, the issue shape, what triggers each code, mapping to a response body and to form fields | entry "Fix a ZodError"; step 4, when shaping error output |
| [codecs-and-transforms.md](references/codecs-and-transforms.md) | the order preprocess, checks, refine, transform and pipe run in; ready codecs | step 4, for a transform or a codec |
| [metadata.md](references/metadata.md) | `.meta()`, `.describe()`, registries | step 4, for metadata |
| [json-schema.md](references/json-schema.md) | `z.toJSONSchema` options, what cannot be represented, `z.fromJSONSchema` | step 4, for a JSON Schema export |
| [testing-schemas.md](references/testing-schemas.md) | test setup, valid and invalid tables, boundary values, asserting on issues, async checks | step 5 |
| [testing-outputs-and-types.md](references/testing-outputs-and-types.md) | testing transforms, defaults, codecs and inferred types | step 5 |
| [zod-3.md](references/zod-3.md) | the Zod 3 form of each API, rules with no Zod 3 form, the upgrade | steps 3 to 5 for a Zod 3 file; entry "Upgrade" |
| `scripts/zod_version.py` | the check of project.md § 1 | step 1 |
| `../zod-review/scripts/zod_scan.py` | the scan of the sibling `zod-review` skill; its options, output and exit codes are in zod-review's SKILL.md § References | step 5 |
| project `docs/foundations/` and `docs/stack/` | the rules in force for the prefixes in `rules:`; the plugin note is the fallback | before the first step |

## When this skill stops or hands over

| Case | Do |
| --- | --- |
| A question only ("does `z.object` keep unknown keys?") | Find the rule in step 3 and answer from it with its ID; a question about a name or a version is answered from api-schemas.md or api-objects.md. Write nothing. |
| A verdict on existing code, a PR or a whole folder | `zod-review`. |
| A request another skill owns | The skill in § Related skills. |
| zod is not installed, or the task needs another zod version | Stop and ask as project.md § 4 says. |
| `tsconfig.json` is not strict, or missing | Do as project.md § 2 row 1 says. |
| `python3` is missing or older than 3.8 | Decide each file by hand, as the last row of project.md § 1's "Then, per file" table says. |
| The project's doc for a prefix in `rules:` has another major version, or lists the rule in `local-changes` | Follow the project and report the difference. |

## Steps

Enter at the step the request needs; every entry starts with step 1.

| Request | Run |
| --- | --- |
| Write or change a schema | steps 1 to 5, then § Report |
| Fix a `ZodError` or a parse that returns the wrong value | step 1; read the issue's `code` in errors.md § Issue codes: what triggers them; then steps 3 to 5, picking rows by what the failing schema does; then § Report |
| Upgrade one file from Zod 3 to Zod 4 | step 1; zod-3.md § One file; step 5; § Report |
| Upgrade a package from Zod 3 to Zod 4 | step 1; zod-3.md § Migrating file by file; step 5; § Report |
| Write tests for an existing schema | steps 1 and 5, then § Report |

1. **Read the project.** Do [project.md](references/project.md) §§ 1-2 on
   every file the task touches, and write down the API of each.
2. **Find where the data enters.** Name the boundary each schema guards
   (handler, server action, env at startup, form resolver, fetch response,
   queue consumer). The schema is parsed there, once
   ([parse-at-boundary.md](references/rules/parse-at-boundary.md)).
3. **Pick the rules.** Read every rule whose row matches the code; the
   first column is what the code does or needs. In a Zod 3 file, read
   zod-3.md § Rules with no Zod 3 form for each rule you pick.

   | The code | Rule |
   | --- | --- |
   | parses input that a caller or another system controls | [ZOD-PARSE-01](references/rules/parse-safeparse-untrusted.md) |
   | has an `async` refine or transform anywhere in the schema | [ZOD-PARSE-02](references/rules/parse-async-schemas.md) |
   | needs a TypeScript type for the data | [ZOD-PARSE-03](references/rules/parse-infer-types.md) |
   | passes parsed data to services or domain functions | [ZOD-PARSE-04](references/rules/parse-at-boundary.md) |
   | receives an object whose extra keys matter | [ZOD-SCHEMA-01](references/rules/schema-unknown-keys.md) |
   | accepts one of several shapes told apart by a field | [ZOD-SCHEMA-02](references/rules/schema-discriminated-union.md) |
   | reads booleans, numbers or dates from env, query strings or form fields | [ZOD-SCHEMA-03](references/rules/schema-coercion-pitfalls.md) |
   | describes a tree or two types that refer to each other | [ZOD-SCHEMA-04](references/rules/schema-recursive-getters.md) |
   | has a field that may be missing, `null` or defaulted | [ZOD-SCHEMA-05](references/rules/schema-optional-default.md) |
   | maps keys to values (`z.record`) | [ZOD-SCHEMA-06](references/rules/schema-record-keys.md) |
   | receives JSON as text (a column, a header, a form field) | [ZOD-SCHEMA-07](references/rules/schema-json-text.md) |
   | checks a value with custom code | [ZOD-REFINE-01](references/rules/refine-no-throw.md), [ZOD-REFINE-02](references/rules/refine-choose-tool.md) |
   | compares two fields (password and confirm, start and end) | [ZOD-REFINE-03](references/rules/refine-cross-field.md) |
   | runs an expensive check after cheaper ones | [ZOD-REFINE-04](references/rules/refine-abort.md) |
   | sets the message a user or a client sees | [ZOD-ERROR-01](references/rules/error-custom-messages.md), [ZOD-ERROR-05](references/rules/error-localization.md) |
   | turns a `ZodError` into a response, form errors or a log line | [ZOD-ERROR-02](references/rules/error-formatting.md), [ZOD-ERROR-03](references/rules/error-no-raw-input.md) |
   | branches or asserts on a validation failure | [ZOD-ERROR-04](references/rules/error-branch-on-code.md) |
   | logs or counts validation failures | [ZOD-OBSERVE-01](references/rules/observe-structured-failures.md) |
   | is a Zod 4 file with a Zod 3 sign (project.md § 1, signs table) | the rule that table's row names |
   | was upgraded from Zod 3 | [ZOD-MIGRATE-06](references/rules/migrate-silent-changes.md) |
   | builds a schema inside a function that runs per request or render | [ZOD-PERF-01](references/rules/perf-module-scope.md) |
   | composes a large object from several others | [ZOD-PERF-02](references/rules/perf-spread-shapes.md) |
   | runs in a browser bundle with a size budget | [ZOD-PERF-03](references/rules/perf-zod-mini.md) |
   | parses on a hot path (many calls per second), zod 4.5 or later | [ZOD-PERF-04](references/rules/perf-compile.md) |
   | has ids or units that must not be swapped | [ZOD-PATTERN-01](references/rules/pattern-branded-ids.md) |
   | converts a value on the way in and back on the way out | [ZOD-PATTERN-02](references/rules/pattern-codec.md) |
   | turns text into a number or another type in steps | [ZOD-PATTERN-03](references/rules/pattern-pipe-stages.md) |
   | exports JSON Schema or OpenAPI | [ZOD-PATTERN-04](references/rules/pattern-json-schema.md) |
   | decides where a schema file lives or who imports it | [ZOD-ARCH-01](references/rules/arch-organize-schemas.md) |
   | changes a schema that clients or stored data already use | [ZOD-ARCH-02](references/rules/arch-evolve-schemas.md) |

4. **Write the change.** Write the Good form of each rule from step 3, in
   the file's API. Take a name or a version from api-schemas.md or
   api-objects.md, never from memory. In a Zod 3 file,
   zod-3.md § Rules with no Zod 3 form decides how each rule is written,
   not `since:`. In a
   Zod 4 file on a zod older than a rule's `since:`, use the rule's Notes
   for an older form; when there is none, ask to upgrade as project.md § 4
   says. A breaking change to a shared schema also asks first
   (project.md § 4).
5. **Prove it.**

   | Check | How | Passes when |
   | --- | --- | --- |
   | Types | the type check command of project.md § 2 | exit 0 |
   | Tests | a test per changed schema, written as testing-schemas.md says, run with the test command of project.md § 2 | exit 0; and with the rule broken once in the schema (the check removed, the bound moved), the case for it fails; then restore the schema |
   | No Zod 3 form or known pitfall left | `python3 ${CLAUDE_SKILL_DIR}/../zod-review/scripts/zod_scan.py <changed files>` | no `high` line on a changed line; each `candidate` on a changed line read, then fixed or named in the report |

   A check that cannot run goes into the report as `not run`, with why.

## Report

As [project.md](references/project.md) § 3 says.

## Related skills

| Situation | Skill |
| --- | --- |
| A verdict on existing Zod code, a PR or a folder | `zod-review` |
| Schemas generated from a Drizzle table (`createInsertSchema`, mass assignment) | `drizzle-zod` |
| The route's validator, status codes and error body in Elysia | `elysia-schema`, `http-contract` |
| Publishing the OpenAPI document of an Elysia API | `elysia-openapi` |
| A form's submission, reset and server errors | `react-form` |
| Wiring a schema into a React Hook Form (`zodResolver`, form types) | `react-hook-form` |
| Wiring a schema into a TanStack Form (`validators`, parse in `onSubmit`) | `tanstack-form` |
| Choosing test levels and cases before writing schema tests | `test-design` |
