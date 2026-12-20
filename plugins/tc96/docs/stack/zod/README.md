---
title: Zod
kind: guide
description: "Index of the Zod tool guides: one file per rule family, with the rule IDs each defines. Read to find which guide defines a ZOD-* rule."
version: 1.0.0
origin: tc96-claude
local-changes: []
aliases: []
---

# Zod

Each guide defines the rules of one family (`KNOW-01`); this index routes an ID to its guide and holds no rule text. The skills `zod-write`, `zod-migrate` and `zod-review` cite the IDs. The shape of a schema, where it lives and how it changes are Schema First's (`SCH-*`, [Schema First](../../foundations/schema-first.md)); the Zod guides state how Zod meets them.

| Guide | Covers | IDs |
| --- | --- | --- |
| [Zod parse](zod-parse.md) | Where and how a Zod schema parses input: safeParse, async schemas, inferred types and the parse boundary | `ZOD-PARSE-01` to `ZOD-PARSE-04` |
| [Zod schema](zod-schema.md) | How to shape a Zod schema: unknown keys, unions, coercion, recursion, optional and default, records and JSON text | `ZOD-SCHEMA-01` to `ZOD-SCHEMA-07` |
| [Zod refine](zod-refine.md) | How custom checks run in a Zod schema: refine, superRefine, transform, cross-field checks and abort | `ZOD-REFINE-01` to `ZOD-REFINE-04` |
| [Zod error](zod-error.md) | How Zod messages and errors are set, shaped, localized, asserted on and kept free of raw input | `ZOD-ERROR-01` to `ZOD-ERROR-05` |
| [Zod observe](zod-observe.md) | How validation failures are logged and counted | `ZOD-OBSERVE-01` |
| [Zod migrate](zod-migrate.md) | What changed from Zod 3 to Zod 4 and what to replace or re-check | `ZOD-MIGRATE-01` to `ZOD-MIGRATE-06` |
| [Zod perf](zod-perf.md) | How to keep Zod schemas cheap to build, type-check, ship and run | `ZOD-PERF-01` to `ZOD-PERF-04` |
| [Zod pattern](zod-pattern.md) | Zod patterns for branded ids, codecs, staged text parsing and JSON Schema export | `ZOD-PATTERN-01` to `ZOD-PATTERN-04` |
| [Zod architecture](zod-arch.md) | Where Zod schemas live, how shared ones derive and how they change once in use | `ZOD-ARCH-01` to `ZOD-ARCH-02` |
