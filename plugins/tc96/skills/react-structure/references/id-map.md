---
generated-by: skills/react/react-structure/scripts/generate-id-map.sh
description: The REACT-ARCH-* rules with severity and whether lint or review enforces each. An index, never a copy of the rule.
generated-at: 2026-12-18
---

# ID map `REACT-ARCH-*`

The **Enforced by** column says whether lint catches it or it depends on human review — that is what decides
whether a finding comes back in the next PR. Regenerate with `bash skills/react/react-structure/scripts/generate-id-map.sh`.

| ID | Severity | Enforced by | Section of the extended body |
| --- | --- | --- | --- |
| `REACT-ARCH-01` | critical | review | — |
| `REACT-ARCH-02` | critical | review | — |
| `REACT-ARCH-03` | critical | review | — |
| `REACT-ARCH-04` | critical | lint (`import/no-cycle`) | why the cycle check catches it |
| `REACT-ARCH-05` | critical | lint | — |
| `REACT-ARCH-06` | critical | lint | — |
| `REACT-ARCH-07` | critical | lint | — |
| `REACT-ARCH-08` | high | review | — |
| `REACT-ARCH-09` | high | review (bench test, § 5) | — |
| `REACT-ARCH-10` | high | lint (`import/no-cycle`) | — |
| `REACT-ARCH-11` | medium | review | — |
| `REACT-ARCH-12` | medium | review | — |

A row with `—` in the last column: the rule is declared in the § 4 table and has no
extended-body subsection of its own. The others do, and that is where the reasoning lives.
