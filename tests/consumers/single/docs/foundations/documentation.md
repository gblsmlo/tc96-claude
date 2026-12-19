---
title: Documentation
version: 1.0.0
origin: tc96 templates, docs/README.md "Rules" and docs/index.md "Precedence", "Adding a doc"
local-changes: none
description: "How this project's docs are organized, headed, ranked and changed: kinds of doc, the Status line, precedence, adding a doc, changing a foundation, and the DOC-* rules."
defines: DOC
---
# Documentation

## 1. Kinds of doc

| Kind | Where | Says | Header |
|---|---|---|---|
| Foundation | `docs/foundations/` | what a rule means and why, for any stack | frontmatter: `version`, `origin`, `local-changes` |
| Stack guide | `docs/stack/` | how one tool applies a foundation | frontmatter: `version`, `origin`, `local-changes` |
| Map | `/ARCHITECTURE.md`, `docs/*.md` | where this project applies each rule, and its registries | `Status:` and `Applies to:` |
| Capability | `docs/capabilities/<c>.md` (monorepo) | what one capability owns, exports and reaches | `Status:` and `Applies to:` |
| Spec | `specs/` | what one feature must do, and its proof | `Status:` and its capability |
| Decision record | `docs/decisions/` | one decision, its context and what it rules out | `Status:` and `Date:` |
| Index | `README.md`, `index.md` of a folder | where things are | none |

## 2. Rules (`DOC-*`)

- **`DOC-01`** The repository is the system of record. A decision taken in a
  chat, a call or another tool lands here as Markdown; what an agent cannot
  find in the repository does not exist for it.
- **`DOC-02`** Every map, capability and spec starts with `Status:` and
  `Applies to:`. Status of a map or capability: draft, verified (matches the
  code) or outdated. Status of a spec: planned, active or shipped.
- **`DOC-03`** A project can hold more than one architecture. `Applies to:` and
  the matrix in [`../index.md`](../index.md) tell which doc governs a decision.
- **`DOC-04`** A rule is defined once, in its foundation. A map cites it by ID
  (`DF-06`) and never restates it.
- **`DOC-05`** `AGENTS.md` points to docs; it never copies their content.
- **`DOC-06`** Leave out what the code already says (file layout, signatures)
  and anything secret.
- **`DOC-07`** Every link is relative and points to a file in this repository,
  or to a public page outside it. A link to another private repository or a
  local path is a finding.
- **`DOC-08`** A registry row missing for something alive in the code is a
  finding, the same as a wrong row.

## 3. Precedence

When two docs disagree, the more specific wins: a capability doc over a map, a
map over a guide, a spec over its capability doc for the feature it covers. A
foundation wins over a map on what it defines. Then fix the loser in the same
change.

## 4. Adding a doc

1. A map goes at the root of `docs/`; a capability as `capabilities/<c>.md`; a
   foundation in `foundations/`; a tool guide in `stack/<tool>/`.
2. Give it the header its kind needs (§ 1) and write it by [writing.md](writing.md).
3. Add or change its row in the matrix of [`../index.md`](../index.md), in every
   column it applies to, and its line in [`../README.md`](../README.md).

## 5. Changing a foundation

A foundation is this project's own copy; it may change.

1. Write a decision record in [`../decisions/`](../decisions/README.md): what
   changes, why, and what the code must change to follow it.
2. Change the foundation, bump its `version` (patch: wording; minor: a new
   rule; major: a rule changes meaning or is removed) and list the decision in
   `local-changes`.
3. Update its row in [README.md](README.md), "In force", and add an entry to
   [CHANGELOG.md](CHANGELOG.md).
4. Fix the maps that cite a rule that changed.
