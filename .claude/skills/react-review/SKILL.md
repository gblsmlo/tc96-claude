---
name: react-review
description: Gives a verdict on React code that already exists — a diff, PR, branch or files — and never fixes it: no code, no patch, no "Fix:" line. Runs the probes of the rules of React and of the sibling families it reads (`react-best-practices`, `react-bundle`, `react-hook`, `react-form`, `react-structure`, and `tanstack-review` when `@tanstack/` is present), reads the hits, looks the severity up in a fixed map, points each error at its rule and the note that declares it, and drops any finding another skill already decided otherwise. Returns block, request changes or approve. Use for "review this", "what is wrong here", "approve or block". Not for writing or fixing code (react-developer and the sibling skills named in each finding), file placement (react-structure), or a performance audit of a whole app by impact tier (react-audit).
source: "[React - Rules of React](../../docs/react/react-rules-of-react.md)"
docs:
  - /reactjs/react.dev
tags:
  - skill
  - react
---

# react-review

> **Source:** the notes under `docs/react/` and `docs/tanstack/`, reached through `references/id-map.md`. This skill owns no rule: it says what to run, read, look up and report. Read-only.

## Scope

React code that **already exists**, bounded by a diff or a file list. A defect in a file outside that bound goes to "Open items" in one line, never into a level.

The review **never fixes**. It writes no code, no patch and no "Fix:" line. Each finding points at the rule and the note that declares it, and names the skill that owns the fix.

| The question is… | Go to |
| --- | --- |
| writing a **new** component or Hook | `react-developer` |
| where this file lives, who imports whom (its probes also run here) | `react-structure` |
| a form with validation | `react-form` |
| the performance of a whole app by impact tier, not one change | `react-audit` |
| applying the fixes of a verdict | `frontend-builder`, or the owner named in the finding |

## Load

| # | Load | Why |
| --- | --- | --- |
| 1 | `${CLAUDE_SKILL_DIR}/references/severity.md` | the fixed levels and the verdict effect |
| 2 | `${CLAUDE_SKILL_DIR}/references/report-format.md` | the finding and the verdict line |
| 3 | `${CLAUDE_SKILL_DIR}/references/id-map.md` | ID to note, section, severity and owner; required before citing |
| 4 | the note of a finding | only the section the map names |
| 5 | the decision tables, at step 5 | `react-best-practices/references/conflicts.md`, `react-bundle/references/precedence.md`, `react-hook/references/precedence.md`, `react-form/references/precedence.md` |

An alias of [React.js](../../docs/react/react-js.md) § 6.2 is never cited. Each reference is opened by the step that names it.

## Steps

1. **Scope.** List the changed files: `git diff --name-only <base>...HEAD`, or the paths given. Review only those.
2. **Structure first.** Run the `react-structure` probes and read `REACT-ARCH-*` hits before any interior finding: moving a file can erase interior findings.
3. **Probe every family once** on the changed files:

   ```bash
   bash "${CLAUDE_SKILL_DIR}/scripts/review.sh" --base main
   bash "${CLAUDE_SKILL_DIR}/scripts/review.sh" <files...>
   ```

   It runs this skill's probes (rules of React, `probes.sh`) and the probes of `react-best-practices`, `react-bundle`, `react-hook`, `react-form`, `react-structure` and, when `@tanstack/` is present, `tanstack-review`. A sibling that is not installed prints `skipped: <name>`. Hits come grouped by severity from the map.

   Probe 0 (environment) changes the verdict of the others: "memoization is missing" under an active React Compiler is an invalid finding. False positives and blind spots: `references/probes.md`.
4. **Read.** Open the hits and the code the probes cannot see, by severity: blocking, high, medium, low. A probe hit is a lead, never a finding until the passage is read. Read for these every time, no probe catches them: `REACT-HOOK-01`, `REACT-CALL-01`, `REACT-CALL-02`, `REACT-PAT-02`, `REACT-PAT-03`, `REACT-PAT-10`, `REACT-ASYNC-09`.
5. **Check the decisions.** Compare each finding with the four tables of the Load step. A finding that contradicts a decision there is invalid and is dropped, with one line saying so. Example: `Promise.all` asked for on per-item database reads, where `drizzle-query` wins (`conflicts.md`).
6. **Report and verdict.** Format and verdict line: `references/report-format.md`. Levels come from `references/severity.md` and `references/id-map.md`; the review never reclassifies.

When a structure finding invalidates the interior (the whole Effect should not exist, the file moves), stop reviewing that interior and report the structure finding.

## Report format

```
[HIGH] `REACT-BP-34` — path/file.tsx:60
<what is wrong, one sentence, observable>
Source: react-best-practices.md § 3.2 · Owner of the fix: tc96:react-best-practices
```

Last line: `block` if any blocking, else `request changes` if any high or a systemic medium (2+ files), else `approve`. No ID and no documented antipattern: "Suggestions (no rule)", apart. Never invent an ID.

## Neighbors

| Layer | Skill |
| --- | --- |
| best practices, composition, waterfalls | `react-best-practices` |
| bundle size, splitting, Suspense streaming | `react-bundle` |
| custom Hooks | `react-hook` |
| native forms, React Hook Form and the submit state | `react-form` |
| folders, imports, boundaries | `react-structure` |
| remote data, routing | `tanstack-query`, `tanstack-router`, reviewed by `tanstack-review` |
| a measured performance audit by impact tier | `react-audit` |
| persistence · HTTP contract | `drizzle-review` · `http-review` |

## Example

`${CLAUDE_SKILL_DIR}/references/example-pr-report.md`: the Record Dialog of tc96-parttens. A high finding (`REACT-BP-34`, `REACT-FRM-01`) read from the code, and a probe hit dropped because `REACT-DOM-03` makes the code correct.

<!-- authoring:start -->
After editing a note under `docs/react/` or `docs/tanstack/`, regenerate the map and check it (source repository only):

```bash
bash skills/react-review/scripts/generate-id-map.sh
bash skills/react-review/scripts/check-consistency.sh
```
<!-- authoring:end -->
