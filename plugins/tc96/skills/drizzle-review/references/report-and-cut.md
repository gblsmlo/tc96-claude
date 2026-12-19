---
description: The four-part format of a drizzle-review finding and the cut between a finding, a section citation and a suggestion with no rule.
---

# Finding format, and the cut

## Finding format

Four parts, the same contract as `react-review`:

```
`RULE-ID` — file:line
<what is wrong, one sentence>
Fix: <concrete change>
See <the rule file, or the note and section>.
```

### Example

```
`DRZ-RQB-01` — apps/api/src/features/tasks/repository.ts:265
The listing calls the aggregate read once per row of the page, inside Promise.all.
Fix: fetch the page's IDs and load references and tags in one query with inArray, grouping by Map.
See Reads note § 4.
```

Rules of the format:

- **Canonical ID required**, checked against `id-map.md` before writing.
- **file:line always.** For a probe, the evidence is the script's output — paste it.
- **Concrete fix.** If the repository already has the right pattern in another file, point at that file: extending the established pattern is worth more than introducing a new one. The build skills (`drizzle-query`, `drizzle-mutation`, `drizzle-zod`) carry executed patterns to point at.
- **One reference:** the rule file of `drizzle`, or the note and section when the rule still lives in a note.

---

## The cut: finding and opinion

**A finding without a rule ID is an opinion**, with three ways out:

1. **There is an ID** → a finding; cite the canonical one.
2. **There is no ID, but a reference section covers it** (a listing without `limit`, offset × keyset, a redundant index, `extras` re-aliasing) → cite the file and the section: "Reads note § 5.1". Do not invent `DRZ-*`.
3. **Neither ID nor section** → a separate "Suggestions (no rule)" section, never mixed in with findings.

**Never invent an ID.** If the scan finds a recurring, real defect with no matching rule, the right product is a **rule proposal** for the family docs — with a suggested ID, the text, the case that motivated it and how it was verified — not a fake citation in the report.
