---
name: react-review
description: Gives a verdict on existing React code (diff, PR, branch, files) and never fixes it: runs the probes of the React families, looks severity up in a fixed map, returns block, request changes or approve. Not for writing code (react-developer).
docs:
  - /reactjs/react.dev
  - ../../docs/react/react-rules-of-react.md
  - ../../docs/react/react-js.md
tags:
  - skill
  - react
rules:
  - REACT-ARCH
  - REACT-ASYNC
  - REACT-BP
  - REACT-BUNDLE
  - REACT-CALL
  - REACT-DOM
  - REACT-EFFECT
  - REACT-FORM
  - REACT-FRM
  - REACT-HK
  - REACT-HOOK
  - REACT-PAT
  - REACT-PERF
  - REACT-PURE
  - REACT-REF
  - REACT-RSC
  - REACT-STATE
  - REACT-UTIL
  - RHF-BRIDGE
  - TSQ-BASE
  - TSQ-CACHE
  - TSQ-MUT
  - TSQ-PATTERN
  - TSQ-SSR
  - TSR-CTX
  - TSR-FILE
  - TSR-LOAD
  - TSR-MATCH
  - TSR-NAV
  - TSR-ROUTE
  - TSR-SEARCH
  - TSR-SPLIT
  - TSR-TREE
  - TSR-VIRTUAL
---

# react-review

Give a verdict on React code that already exists, bounded by a diff or a file list. A defect in a file outside that bound goes to "Open items" in one line, never into a level. The review never fixes: it writes no code, no patch and no "Fix:" line. Each finding points at the rule and the note that declares it (the notes under `docs/react/` and `docs/tanstack/`, reached through [id-map.md](references/id-map.md)) and names the skill that owns the fix. The skill owns no rule and is read-only.

## References

Each is opened by the step that names it. An alias of [React.js](../../docs/react/react-js.md) § 6.2 is never cited.

| File | Holds | Read at |
| --- | --- | --- |
| [severity.md](references/severity.md) | the fixed levels and the verdict effect | step 6; first read |
| [report-format.md](references/report-format.md) | the finding and the verdict line | step 6; first read |
| [id-map.md](references/id-map.md) | ID to note, section, severity and owner; required before citing | step 4, step 6 |
| the note of a finding | only the section the map names | step 4 |
| `../react-best-practices/references/conflicts.md`, `../react-bundle/references/precedence.md`, `../react-hook/references/precedence.md`, `../react-form/references/precedence.md` | the four decision tables | step 5 |
| [probes.md](references/probes.md) | false positives and blind spots of the probes | step 3 |
| [example-pr-report.md](references/example-pr-report.md) | the Record Dialog of tc96-parttens: a high finding (`REACT-BP-34`, `REACT-FRM-01`) read from the code, and a probe hit dropped because `REACT-DOM-03` makes the code correct | step 6, for the shape |
| `scripts/review.sh`, `scripts/probes.sh` | the probes of step 3 | step 3 |
| `scripts/generate-id-map.sh`, `scripts/check-consistency.sh` | regenerate the map and check it after editing a note (source repository only) | after editing a note |
| project `docs/foundations/` and `docs/stack/` | the rules in force for the prefixes in `rules:`; the plugin note is the fallback | before the first step |

## When this skill stops or hands over

| Case | Do |
| --- | --- |
| Writing a new component or Hook | `react-developer`. |
| Where this file lives, who imports whom | `react-structure` (its probes also run here). |
| A form with validation | `react-form`. |
| The performance of a whole app by impact tier, not one change | `react-audit`. |
| Applying the fixes of a verdict | `frontend-builder`, or the owner named in the finding. |
| The project's doc for a prefix in `rules:` has another major version, or lists the rule in `local-changes` | Follow the project and report the difference. |

## Steps

1. **Scope.** List the changed files: `git diff --name-only <base>...HEAD`, or the paths given. Review only those.
2. **Structure first.** Run the `react-structure` probes and read `REACT-ARCH-*` hits before any interior finding: moving a file can erase interior findings.
3. **Probe every family once** on the changed files:

   ```bash
   bash "${CLAUDE_SKILL_DIR}/scripts/review.sh" --base main
   bash "${CLAUDE_SKILL_DIR}/scripts/review.sh" <files...>
   ```

   It runs this skill's probes (rules of React, `probes.sh`) and the probes of `react-best-practices`, `react-bundle`, `react-hook`, `react-form`, `react-structure` and, when `@tanstack/` is present, `tanstack-review`. A sibling that is not installed prints `skipped: <name>`. Hits come grouped by severity from the map.

   Probe 0 (environment) changes the verdict of the others: "memoization is missing" under an active React Compiler is an invalid finding. False positives and blind spots: [probes.md](references/probes.md).
4. **Read.** Open the hits and the code the probes cannot see, by severity: blocking, high, medium, low. A probe hit is a lead, never a finding until the passage is read. Read for these every time, no probe catches them: `REACT-HOOK-01`, `REACT-CALL-01`, `REACT-CALL-02`, `REACT-PAT-02`, `REACT-PAT-03`, `REACT-PAT-10`, `REACT-ASYNC-09`.
5. **Check the decisions.** Compare each finding with the four decision tables listed in References. A finding that contradicts a decision there is invalid and is dropped, with one line saying so. Example: `Promise.all` asked for on per-item database reads, where `DRZ-QUERY` wins (`conflicts.md`).
6. **Report and verdict.** Format, verdict line and the rule for findings with no ID: [report-format.md](references/report-format.md). Levels come from [severity.md](references/severity.md) and [id-map.md](references/id-map.md); the review never reclassifies. Never invent an ID.

When a structure finding invalidates the interior (the whole Effect should not exist, the file moves), stop reviewing that interior and report the structure finding.

## Related skills

| Layer | Skill |
| --- | --- |
| best practices, composition, waterfalls | `react-best-practices` |
| bundle size, splitting, Suspense streaming | `react-bundle` |
| custom Hooks | `react-hook` |
| native forms, React Hook Form and the submit state | `react-form` |
| folders, imports, boundaries | `react-structure` |
| remote data, routing | `tanstack-query`, `tanstack-router`, reviewed by `tanstack-review` |
| a measured performance audit by impact tier | `react-audit` |
| persistence · HTTP contract | no skill (`docs/drizzle/README.md`) · `http-review` |
