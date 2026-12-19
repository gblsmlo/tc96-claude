---
description: The file layout, the coverage matrix, the audit report and four probes for plain files.
---

# Templates and probes

## Layout for plain files

```
test-cases/
  <area>/
    <feature>.md
```

One file per feature, one table per file. The columns are fixed so the probes below can read them.

```markdown
# <Area> · <Feature>

Origin: <link to the story, spec or criteria list>

| ID | Scenario | Origin | Type | Level | Priority | Tags | Proof |
| --- | --- | --- | --- | --- | --- | --- | --- |
| AREA-FEATURE-01 | <what must be true> | <criterion id> | automated | integration | critical | smoke | `path/to/file.test.ts::test name` |
| AREA-FEATURE-02 | <what must be true> | <criterion id> | manual | e2e | high | regression | manual |
| AREA-FEATURE-03 | <what must be true> | <criterion id> | automated | unit | normal | | |

## Gaps

- AREA-FEATURE-03: no proof yet. Decides: <person or role>.

## Retired

- AREA-FEATURE-09: <why>. The ID is not reused.
```

- Proof for an automated scenario is the test path in backticks, then `::` and the test name.
- An empty Proof on an automated scenario is a gap and appears under `## Gaps`.

## Coverage matrix

| Criterion | Scenario | Proof (`file:line`) | Level | Verdict | Reason |
| --- | --- | --- | --- | --- | --- |
| `<criterion id>` | `AREA-FEATURE-01` | `path/to/file.test.ts:42` | integration | `proves` | the assertion checks the body and the stored row |
| `<criterion id>` | `AREA-FEATURE-02` | `path/to/file.test.ts:77` | integration | `loose` | asserts the status only |
| `<criterion id>` | none | none | none | `missing` | no scenario names this criterion |

`proves`: the proof fails if the criterion is false. `loose`: it would still pass. `missing`: there is no proof.

## Audit report

```markdown
# Test management audit · <scope> · <date>

## Tree
| Area | Features | Scenarios | Proven |
| --- | --- | --- | --- |

## Findings
1. **<class> · <severity>** `<ID or file:line>`: <what is wrong>. Breaks: <criterion>. Fix: <smallest change>.
   - Fact: <what was read or run, with the source>.
   - Inference: <claim>, because <support>. (only when there is one)

## Gaps
- <criterion or scenario>: <what is missing>. Decides: <who>.

## Lists
- Smoke (<n>): <IDs>
- Regression (<n>): <area>, <area>

## What was not checked
- <one line each>
```

## Probes for plain files

Run from the repository root, with the layout above. Each prints nothing when the tree is clean.

1. **Repeated IDs** (`unstable-id`):

   ```bash
   grep -rhoE '^\| [A-Z]+-[A-Z]+-[0-9]+' test-cases | sort | uniq -d
   ```

2. **Scenarios with no origin** (`orphan`):

   ```bash
   find test-cases -name '*.md' -exec awk -F'|' '/^\| [A-Z]+-[A-Z]+-[0-9]+/ && $4 ~ /^[ ]*$/ { gsub(/ /, "", $2); print FILENAME ": " $2 }' {} +
   ```

3. **Proofs that point to a missing file** (`stale`):

   ```bash
   find test-cases -name '*.md' -exec awk -F'|' '/^\| [A-Z]+-[A-Z]+-[0-9]+/ && $9 ~ /`/ { gsub(/ /, "", $2); print $2 "\t" $9 }' {} + |
     while IFS=$'\t' read -r id proof; do
       target=$(printf '%s' "$proof" | sed -E 's/^[^`]*`([^`:]+).*/\1/')
       [ -f "$target" ] || echo "stale: $id -> $target"
     done
   ```

4. **Titles that may hold two scenarios** (`title`, a hint to read, not a verdict):

   ```bash
   find test-cases -name '*.md' -exec awk -F'|' '/^\| [A-Z]+-[A-Z]+-[0-9]+/ && $3 ~ / (and|or) / { gsub(/ /, "", $2); print FILENAME ": " $2 }' {} +
   ```

A probe covers only the fields it reads. Missing criteria, loose proofs, wrong levels and thin features need a read of the criteria and the tests.
