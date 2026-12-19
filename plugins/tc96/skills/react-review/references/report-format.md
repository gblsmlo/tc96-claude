---
description: The shape of a finding and of the verdict line; the review points and never fixes.
---

# Report format

The review points; it never fixes. No code, no patch and no `Fix:` line appear anywhere in a report. Severity comes from `id-map.md` and is never reclassified (`severity.md`).

## A finding

Three lines, always:

```
[HIGH] `REACT-BP-34` — path/file.tsx:60
<what is wrong, one sentence, observable>
Source: react-best-practices.md § 3.2 · Owner of the fix: tc96:react-best-practices
```

- The level is in capitals and comes from the `id-map.md` row of the ID.
- The ID is the canonical one, never an alias from `react-js.md` § 6.2.
- `Source:` is the note and section that declare the rule. `Owner of the fix:` is the owner skill in the same `id-map.md` row.
- No ID, but a documented antipattern: cite the section instead of an ID.
- Neither: it goes to "Suggestions (no rule)". An ID is never invented.

## Verdict

- `block` when there is any blocking finding.
- Otherwise `request changes` when there is any high finding, or a medium one that is systemic (the same rule confirmed in 2 or more files).
- Otherwise `approve`, with the remaining findings as comments.

## Structure

In this order. Empty sections are left out, except "Not verified".

1. Scope: the files reviewed and the base ref.
2. Environment: lint net, StrictMode, React Compiler, what the probes could not run.
3. Blocking
4. High
5. Medium
6. Low
7. Dropped by a decision: each lead another skill decided otherwise, one line each, naming the table (`conflicts.md` or a `precedence.md`).
8. Suggestions (no rule)
9. Not verified
10. `Verdict: block | request changes | approve`

## Closing obligations

1. A missing enforcement net (lint, StrictMode) is the first finding of its level.
2. Findings are ordered by severity, not by file.
3. Every lead dropped by a decision table is stated in one line.
4. What was not verified is declared. A problem outside the scope goes to "Open items", not into the findings.
5. Read-only: the review creates and edits no file and runs no formatter.
