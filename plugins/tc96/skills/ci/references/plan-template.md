---
description: "The CI plan document: today measured, findings, phases F0 to F5, use cases, local proof, decisions for the person."
---

# CI plan template

Write the plan in the person's language; keep commands, file names and IDs as they are. Every number comes from
step 0 or a measured run; a number you did not measure is marked "inference".

```markdown
# CI/CD plan — <repository>

## Today (measured <date>)
- Workflows: <name — triggers — jobs — services — secrets>
- Main: <n> of the last <m> runs green; failures: <cause, run link>
- Suite: <time>, <workspaces>, <tests>; slowest job <name> <time>
- Safety: <unpinned uses>, <permissions>, <zizmor findings>
- Paid steps: <which run on every PR, their cost driver>

## Findings
| ID | Where | Evidence | Fix | Phase |
| --- | --- | --- | --- | --- |
| CI-03 | package.json:37 | `--sequential` stops at the first failure (log excerpt) | `--no-exit-on-error` in the full run | F1 |

## Phases
### F0 — Green main
Goal · use cases · files · local proof · GitHub proof · decision for the person
### F1 — Plan and parallel jobs
...
### F2 — Agent review by label
...
### F3 — Repository jobs and port
...
### F4 — Cost and speed (measured against "Today")
...
### F5 — Governance (required check `ci-ok`, budgets, agent guide)
...

## Use cases
| Who / event | What runs | What it costs | Why |
| --- | --- | --- | --- |
| draft PR push | static | 1 short job | feedback without paying for the suite |
| PR touching only docs | static | 1 short job | nothing a test reads changed |
| PR touching one package | static, typecheck, affected unit (+ jobs by globs) | parallel, minutes | the change and its dependents |
| PR touching the lockfile or `.github/` | everything | full | nothing ties it to one workspace |
| push to main | everything, every test | full | the branch everyone builds on is fully proven |
| label `review:<kind>` | one agent review | one paid run | on demand, label removed after |

## Local proof
<commands per phase, from local-proof.md>

## Decisions for the person
- <required check>, <budget for paid reviews>, <secrets to add>, <what to stop running automatically>
```

Rules for the plan:

- Phases stay in order (F0 first). A phase that does not apply says why in one line.
- Use cases cite real events of the repository (draft, label, push, tag, schedule).
- "Market-validated" claims cite where they come from (GitHub docs, the action's docs, a public benchmark) or are
  dropped.
- The plan never edits branch protection, secrets or billing; it lists them as decisions.
