---
description: The 34 review checks in run order, the severity of a finding and which checks the scan answers first.
---

# Checklist

The checks of a Zod review, in the order they are run, the severity of a
finding, and which checks the scan answers first. Every rule body lives in
`../../zod/references/rules/`; the Rule column links it, and this file
never restates it.

## 1 Checks

Run every row on every file in scope whose API is in the row's API column
(`3, 4` runs everywhere; `4` is skipped in a Zod 3 file). "Scan" in How
means the row is first answered by the scan (§ 3); the rest is read.

| # | Check | How | Passes when | Rule | API | Severity |
| --- | --- | --- | --- | --- | --- | --- |
| **Boundary and parsing** | | | | | | |
| 1 | Untrusted input is parsed with `safeParse` | Find each handler, action, consumer and `fetch` that reads outside data; read the parse call | the failure is handled where it is parsed; `parse` only at startup or where a failure is a bug | [ZOD-PARSE-01](../../zod/references/rules/parse-safeparse-untrusted.md) | 3, 4 | high |
| 2 | Async checks use an async parse | Scan; then follow each schema with an `async` refine or transform to its parse calls, in every file that imports it | every parse of that schema is async | [ZOD-PARSE-02](../../zod/references/rules/parse-async-schemas.md) | 3, 4 | critical |
| 3 | Types come from the schema | Search for an `interface` or `type` with the same fields as a schema | none | [ZOD-PARSE-03](../../zod/references/rules/parse-infer-types.md) | 3, 4 | medium |
| 4 | Data is parsed once, at the boundary | Follow the parsed value inward; look for a second parse of the same data, or `unknown` passed to domain code | one parse per entry point | [ZOD-PARSE-04](../../zod/references/rules/parse-at-boundary.md) | 3, 4 | medium |
| **Schema shape** | | | | | | |
| 5 | Unknown keys are handled on purpose | For each object at a boundary, decide what an extra key should do | the object's mode matches the rule's table for that boundary | [ZOD-SCHEMA-01](../../zod/references/rules/schema-unknown-keys.md) | 3, 4 | high |
| 6 | Tagged unions are discriminated | Find `z.union` of objects that share a literal field | the rule's Good form | [ZOD-SCHEMA-02](../../zod/references/rules/schema-discriminated-union.md) | 3, 4 | low |
| 7 | No coercion pitfall on text input | Scan; then read each `z.coerce.number` and `z.coerce.date` on env, query or form input | none of the rule's table rows can happen | [ZOD-SCHEMA-03](../../zod/references/rules/schema-coercion-pitfalls.md) | 3, 4 | high |
| 8 | Optional, nullable and defaults match the data | Read each `.optional`, `.nullable`, `.default`, `.prefault`, `.catch` | the modifier matches what the caller may send and what the code expects back | [ZOD-SCHEMA-05](../../zod/references/rules/schema-optional-default.md) | 3, 4 | medium |
| 9 | Records with enum keys are meant to be exhaustive | Read each `z.record` with an enum or literal key | every key is required on purpose | [ZOD-SCHEMA-06](../../zod/references/rules/schema-record-keys.md) | 3, 4 | medium |
| 10 | JSON text is decoded before validation | Find `z.json()` or `z.string()` that holds JSON | the text is decoded before its shape is checked | [ZOD-SCHEMA-07](../../zod/references/rules/schema-json-text.md) | 3, 4 | medium |
| 11 | Recursive schemas keep their types | Read self-referencing schemas | the rule's Good form | [ZOD-SCHEMA-04](../../zod/references/rules/schema-recursive-getters.md) | 4 | low |
| **Refinements and transforms** | | | | | | |
| 12 | No `throw` in a check or transform | Scan | issues are added through `ctx`, or the check returns `false` | [ZOD-REFINE-01](../../zod/references/rules/refine-no-throw.md) | 3, 4 | critical |
| 13 | The right tool for each custom step | Read each `refine`, `superRefine`, `transform`, `preprocess`, `pipe` | each matches the rule's decision table | [ZOD-REFINE-02](../../zod/references/rules/refine-choose-tool.md) | 4 | medium |
| 14 | Cross-field errors land on a field | Read object-level `refine` and `superRefine` | each issue has a `path`, and `when` is set where the rule says | [ZOD-REFINE-03](../../zod/references/rules/refine-cross-field.md) | 4 | medium |
| 15 | Expensive checks do not run on invalid input | Read checks that hit the network or the database | the rule's Good form | [ZOD-REFINE-04](../../zod/references/rules/refine-abort.md) | 4 | low |
| **Errors and logs** | | | | | | |
| 16 | No raw input leaves the process | Scan; then read every place a `ZodError` or its issues reach a response or a log | clients get path and message only; logs get path and code, never values | [ZOD-ERROR-03](../../zod/references/rules/error-no-raw-input.md) | 3, 4 | critical |
| 17 | Errors are formatted with the current helpers | Scan; then read each response or form mapping | the rule's Good form | [ZOD-ERROR-02](../../zod/references/rules/error-formatting.md) | 4 | low |
| 18 | Code branches on code and path, not text | Search for comparisons, `.includes(` or regexes on issue messages, in code and tests | branches and assertions use `code` and `path` | [ZOD-ERROR-04](../../zod/references/rules/error-branch-on-code.md) | 3, 4 | medium |
| 19 | Messages are set with `error` | Scan; then read message options | the rule's Good form | [ZOD-ERROR-01](../../zod/references/rules/error-custom-messages.md) | 4 | low |
| 20 | Failures are observable | Read each boundary's failure branch | a structured log or metric as the rule's Good form, no values | [ZOD-OBSERVE-01](../../zod/references/rules/observe-structured-failures.md) | 3, 4 | low |
| **Zod 3 forms in a Zod 4 file** | | | | | | |
| 21 | No Zod 3 API | Scan; then search for each sign of `../../zod/references/project.md § 1` (signs table) | no sign is present; a sign found is a finding of the rule its row names | [ZOD-MIGRATE-01](../../zod/references/rules/migrate-string-formats.md), [-02](../../zod/references/rules/migrate-enum.md), [-03](../../zod/references/rules/migrate-error-param.md), [-04](../../zod/references/rules/migrate-object-api.md), [-05](../../zod/references/rules/migrate-function.md), [ZOD-SCHEMA-06](../../zod/references/rules/schema-record-keys.md), [ZOD-ERROR-04](../../zod/references/rules/error-branch-on-code.md) | 4 | high |
| 22 | The upgrade did not change accepted data | For a file that moved from Zod 3 in the change, go through each row of the rule's table | each changed behaviour is intended or covered by a test | [ZOD-MIGRATE-06](../../zod/references/rules/migrate-silent-changes.md) | 4 | high |
| **Performance and organization** | | | | | | |
| 23 | Schemas are built once | Search for schema constructors inside functions, components and handlers | schemas and their variants live at module scope | [ZOD-PERF-01](../../zod/references/rules/perf-module-scope.md) | 3, 4 | medium |
| 24 | Large compositions spread shapes | Read chains of three or more `.extend` | the rule's Good form | [ZOD-PERF-02](../../zod/references/rules/perf-spread-shapes.md) | 3, 4 | low |
| 25 | One schema per contract | Search for two schemas of the same payload, or a client copy of a server schema | one schema, imported by both sides | [ZOD-ARCH-01](../../zod/references/rules/arch-organize-schemas.md) | 3, 4 | medium |
| 26 | Shared schemas evolve additively | In a diff, read each change to a schema that clients or stored data use | the rule's Good form | [ZOD-ARCH-02](../../zod/references/rules/arch-evolve-schemas.md) | 3, 4 | high |
| **Tests** | | | | | | |
| 27 | Each boundary schema has tests | Find the test file of each schema in scope | it covers the list of `../../zod/references/testing-schemas.md § What to test` | [ZOD-ERROR-04](../../zod/references/rules/error-branch-on-code.md) for its assertions | 3, 4 | medium |
| **Messages, bundle and patterns** | | | | | | |
| 28 | Messages users read are in their language | Find where messages reach a user; look for `z.config` with a locale | the locale is set once, as the rule says | [ZOD-ERROR-05](../../zod/references/rules/error-localization.md) | 4 | low |
| 29 | `zod/mini` only where the bundle needs it | Find imports of `"zod/mini"` and the bundle budget, if any | the rule's conditions hold | [ZOD-PERF-03](../../zod/references/rules/perf-zod-mini.md) | 4 | low |
| 30 | Hot-path schemas are compiled | Find parse calls on paths that run many times per second, on zod 4.5 or later | the rule's Good form, or the path is not hot | [ZOD-PERF-04](../../zod/references/rules/perf-compile.md) | 4 | low |
| 31 | Ids and units that must not mix are branded | Find functions that take two ids or two amounts of the same base type | the rule's Good form | [ZOD-PATTERN-01](../../zod/references/rules/pattern-branded-ids.md) | 3, 4 | low |
| 32 | Two-way conversions use a codec | Find a parse transform paired with a hand-written serializer for the same field | the rule's Good form | [ZOD-PATTERN-02](../../zod/references/rules/pattern-codec.md) | 4 | medium |
| 33 | Text becomes a typed value in stages | Read transforms that convert text and then check the result by hand | the rule's Good form | [ZOD-PATTERN-03](../../zod/references/rules/pattern-pipe-stages.md) | 3, 4 | low |
| 34 | JSON Schema export picks `io` and `target` | Find `z.toJSONSchema` calls | the options are set as the rule says | [ZOD-PATTERN-04](../../zod/references/rules/pattern-json-schema.md) | 4 | medium |

## 2 Severity

The Severity column is the default. This table decides; a rule file never
does.

| Severity | When |
| --- | --- |
| critical | can crash a request, leak data, or accept data the code assumes was rejected |
| high | wrong data is accepted or refused in normal use, or a Zod 3 form does nothing in Zod 4 |
| medium | a type, message or structure problem that will cause a bug later |
| low | style, speed or clarity, with no wrong result today |

Raise a finding one level when the input comes from outside the
organization (public API, webhook, form); lower it one level for test-only
or build-time code. Say why in the finding.

## 3 What the scan answers

The scan and its output are described in the skill's SKILL.md § References.
Which checklist row each scan rule answers:

| Scan rule | Level | Row |
| --- | --- | --- |
| ZOD-MIGRATE-01 string format as a method | high | 21 |
| ZOD-MIGRATE-02 `z.nativeEnum` | high | 21 |
| ZOD-MIGRATE-03 `required_error`, `invalid_type_error`, `errorMap` | high | 19, 21 |
| ZOD-MIGRATE-04 `.merge`, `.passthrough`, `.deepPartial` | candidate | 21 |
| ZOD-MIGRATE-05 `z.function().args()` or `z.function().returns()` | high | 21 |
| ZOD-ERROR-02 `.format()`, `.flatten()` on an error | candidate | 17 |
| ZOD-ERROR-03 `reportInput: true` | high | 16 |
| ZOD-SCHEMA-03 `z.coerce.boolean` | high | 7 |
| ZOD-REFINE-01 `throw` inside a `refine`, `superRefine`, `transform`, `check`, `overwrite` or `z.preprocess` call | high | 12 |
| ZOD-PARSE-02 sync parse in a file with an async check | candidate | 2 |

A `high` line in scope is a finding. A `candidate` is a place to read; it
becomes a finding only when the code confirms it. A row the scan does not
cover is never passed because the scan was clean.
