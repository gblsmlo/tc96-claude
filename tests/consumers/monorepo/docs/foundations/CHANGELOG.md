# Foundations — Changelog

Each entry says what changed in a foundation and what this project must change to follow it. A local change to a foundation adds an entry here too ([documentation.md](documentation.md), "Changing a foundation").

## Writing

Each entry says what changed and what a project must change to follow it.

### 1.0.0

First version in the project templates, copied from tc96-claude `docs/foundations/writing.md` 1.0.0: how docs, skill and agent descriptions and error messages are written so they are found by search and read on their own.

#### What a project must change

1. Give each doc the frontmatter of [writing.md](writing.md) § 2.
2. Nothing in code.

## Data Flow

Each entry says what changed and what a project must change to follow it. Versions follow [README](data-flow.md) § 15.

### 1.1.0 — 2026-12-18

The schema rules move to [Schema First](schema-first.md), a discipline of its own.

| Before | Now |
|---|---|
| `DF-MONO-01`: the contract's entry imports only Zod | `SCH-05`, same meaning; the row in [monorepo.md](data-flow-monorepo.md) § 8 points to it |
| the contract "inferred downstream" cited `BFF-07` alone | `SCH-02`, `SCH-03` in [monorepo.md](data-flow-monorepo.md) § 2 and [README](data-flow.md) § 3 |

#### What a project must change

1. Update the line in `ARCHITECTURE.md` to "Data flow: tc96 Data Flow 1.1.0" and add "Schemas: tc96 Schema First 1.0.0".
2. Nothing in code: `DF-MONO-01` keeps its meaning under `SCH-05`.

### 1.0.0 — 2026-12-18

First version as a discipline of the plugin. It replaces the copies that lived in the project templates: `docs/design-docs/data-flow.md` and `docs/design-docs/data-flow-bff.md`.

#### Changed from the template copies

| Before | Now | Why |
|---|---|---|
| `Result<T> = { ok: true … } \| { ok: false … }` as the one shape | three classes of outcome (value, refusal, failure); the tool notes fix the encoding (`DF-08`) | the BFF already returned values and refusals and threw failures; the two docs disagreed |
| six error codes: `validation`, `unauthorized`, `forbidden`, `not_found`, `conflict`, `unavailable` | four common refusals (`unauthenticated`, `forbidden`, `not_found`, `conflict`) plus the command's own, and three failures (`invalid`, `unavailable`, `unexpected`) | business refusals had no place; `validation` after a shared-schema parse is drift, not a mistake of the person |
| `conflict` carried `currentVersion` | `conflict` carries nothing; the screen refetches | the refetch gives the current state and version |
| key created by the application action | key created once per intent, before the first attempt; in the BFF, at the submit, in the mutation's variables (`DF-06`, `DF-BFF-08`) | the BFF created it in the component; the rule is about its lifetime, not its file |
| `unavailable` → retry with the same key, at any layer | only `unavailable`, at one layer, with the same key; the BFF does not retry mutations (`DF-12`) | the reliability doc already forbade retrying writes in the client |
| discard an older version: rule without code | `onSuccess` keeps a newer cached version (`DF-BFF-07`) | the BFF example overwrote the cache without comparing |
| `isRefusal`, `forbiddenFrom`, `isForbidden` used, not defined | defined once in `features/core/refusals.ts` ([bff.md](data-flow-bff.md) § 3) | the example did not compile |
| `.server.ts` typed from `.functions.ts` | `.server.ts` takes its types from the contract (`DF-BFF-05`) | it closed an import cycle |
| no version check in the store | compare-and-set in one statement (`DF-MONO-04`) | a read followed by a write lets two writers pass |
| no status map for refusals | one status and one `reason` per outcome ([monorepo.md](data-flow-monorepo.md) § 5) | the BFF told a version conflict from a key still running by an undocumented body |
| no theory | § 13 Foundations and § 14 Lineage, with references | planning cites the rule and its foundation |

#### What a project must change

1. Delete `docs/design-docs/data-flow.md` and `docs/design-docs/data-flow-bff.md`; add the line "Data flow: tc96 Data Flow 1.0.0" to `ARCHITECTURE.md`.
2. Rename the outcomes in code: `validation` → `invalid` (thrown), `unauthorized` → `unauthenticated`.
3. Add `features/core/refusals.ts` and `features/core/version.ts` as in [bff.md](data-flow-bff.md) § 3.
4. In each optimistic mutation, keep a newer cached version in `onSuccess`.
5. In the API, give each 409 and 422 a `reason` from [monorepo.md](data-flow-monorepo.md) § 5, and make each version check a single compare-and-set statement.
6. In `RELIABILITY.md`, replace the table of answers per idempotency key with a link to [README](data-flow.md) § 3 and [monorepo.md](data-flow-monorepo.md) § 5: a write with no key is `invalid` (422), not 400. Data Flow wins over the project's docs on behavior and statuses ([README](data-flow.md) § 8).

## Schema First

Each entry says what changed and what a project must change to follow it. Versions follow [README](schema-first.md) § 14.

### 1.0.2 — 2026-12-19

The skills `schema-write` and `schema-review` are removed. § 13 "Skill contract" is removed (Foundations is now § 13, Versions § 14). The "Written by" column of § 2 is now "Tool rules": the tool guide and skill that apply to each kind.

#### What a project must change

Nothing in its rules. Replace any mention of `schema-write` or `schema-review` with this note and the tool guides of § 2. Update the line in `ARCHITECTURE.md` to "Schemas: tc96 Schema First 1.0.2".

### 1.0.1 — 2026-12-19

Wording only. The tool notes that encode `SCH-*` are now the Zod guides (`ZOD-*`) and the Drizzle guides; the text points to them and lists the IDs each encodes. The antipattern fixes name `DRZ-ZOD-01` and `DRZ-ZOD-03`.

#### What a project must change

Nothing. Update the line in `ARCHITECTURE.md` to "Schemas: tc96 Schema First 1.0.1".

### 1.0.0 — 2026-12-18

First version as a discipline of the plugin. It gathers the schema rules that were stated in several places.

#### Where each rule lived before

| Rule now | Was stated in |
|---|---|
| `SCH-01` (kinds and places) | the skill `contract`, `references/placement.md` § 3; [Feature Architecture Mental Model](feature-architecture-mental-model.md) § 2; the generic layout of `zod`'s `ZOD-ARCH-01` notes |
| `SCH-03` (types derived) | `BFF-07` (kept, as the client's case); `ELYSIA-TYPE-01`; `ZOD-ARCH-01`; `contract`'s `references/shape.md` § 5 |
| `SCH-04` (one source) | `ZOD-ARCH-01`; `DRZ-ZOD-01`; `contract`'s `references/placement.md` § 3 |
| `SCH-05` (contract entry) | `DF-MONO-01`; `contract`'s `references/placement.md` § 2 |
| `SCH-06`, `SCH-07` (allow-lists) | `DRZ-ZOD-03`; `contract`'s `references/shape.md` §§ 2-3 |
| `SCH-08` (value and transport) | `DRZ-ZOD-04`; `contract`'s `references/placement.md` § 3 row 2 and `shape.md` § 2 |
| `SCH-09` (drift test) | [Feature Architecture Mental Model](feature-architecture-mental-model.md) "Contract drift"; `contract`'s `references/proofs.md` |
| `SCH-10` (add, never narrow) | `contract`'s `references/shape.md` § 6 |

The skill `contract` is now `schema-write`; `schema-review` is new.

#### What a project must change

1. Add the line "Schemas: tc96 Schema First 1.0.0" to `ARCHITECTURE.md`.
2. Findings and plans cite `SCH-05` for `DF-MONO-01`; the old ID stays valid with the same meaning.
3. A project doc that restates where a schema lives or how it derives replaces the text with a link to [README](schema-first.md) §§ 2-4.
