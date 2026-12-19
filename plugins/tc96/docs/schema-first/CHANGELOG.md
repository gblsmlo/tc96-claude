# Schema First — Changelog

Each entry says what changed and what a project must change to follow it. Versions follow [README](README.md) § 15.

## 1.0.0 — 2026-12-18

First version as a discipline of the plugin. It gathers the schema rules that were stated in several places.

### Where each rule lived before

| Rule now | Was stated in |
|---|---|
| `SCH-01` (kinds and places) | the skill `contract`, `references/placement.md` § 3; [mental-model.md](../architecture/mental-model.md) § 2; the generic layout of `zod`'s `ZOD-ARCH-01` notes |
| `SCH-03` (types derived) | `BFF-07` (kept, as the client's case); `ELYSIA-TYPE-01`; `ZOD-ARCH-01`; `contract`'s `references/shape.md` § 5 |
| `SCH-04` (one source) | `ZOD-ARCH-01`; `DRZ-ZOD-01`; `contract`'s `references/placement.md` § 3 |
| `SCH-05` (contract entry) | `DF-MONO-01`; `contract`'s `references/placement.md` § 2 |
| `SCH-06`, `SCH-07` (allow-lists) | `DRZ-ZOD-03`; `contract`'s `references/shape.md` §§ 2-3 |
| `SCH-08` (value and transport) | `DRZ-ZOD-04`; `contract`'s `references/placement.md` § 3 row 2 and `shape.md` § 2 |
| `SCH-09` (drift test) | [mental-model.md](../architecture/mental-model.md) "Contract drift"; `contract`'s `references/proofs.md` |
| `SCH-10` (add, never narrow) | `contract`'s `references/shape.md` § 6 |

The skill `contract` is now `schema-write`; `schema-review` is new.

### What a project must change

1. Add the line "Schemas: tc96 Schema First 1.0.0" to `ARCHITECTURE.md`.
2. Findings and plans cite `SCH-05` for `DF-MONO-01`; the old ID stays valid with the same meaning.
3. A project doc that restates where a schema lives or how it derives replaces the text with a link to [README](README.md) §§ 2-4.
