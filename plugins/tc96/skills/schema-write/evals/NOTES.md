# schema-write — eval notes (recorded as `contract`)

Results of each eval run, the graders that still fail and what to improve
next. The skill is kept as it is until one of the items below is taken up.

## Runs

### 2026-12-18

```bash
claude plugin eval plugins/tc96/skills/contract --scaffold --allow-tools Bash Write Edit --trust-plugin --no-publish --runs 3 -j 2
```

Claude 2.1.341, agent model claude-opus-5-5, judge haiku, 3 runs per case,
with and without the skill. 1702 s, USD 13.42.

| Case | With | Without | Delta |
| --- | --- | --- | --- |
| `billing-placement-question` | 0.89 | 0.44 | +0.44 |
| `invoices-contract-first` | 0.86 | 0.31 | +0.56 |
| `orders-drift` | 0.97 | 0.73 | +0.24 |
| `single-app-asks` | 0.75 | 0.25 | +0.50 |
| Mean | 0.87 | 0.43 | +0.44 |

No case passed every grader in a run, so the command exits 1 at the
default threshold of 1.0.

## Graders that fail with the skill

| Case · grader | With | Likely cause | Improvement |
| --- | --- | --- | --- |
| `invoices-contract-first` · 06 title rule reused from the answer schema | 0/3 | shape.md § 2 says it in one bullet; step 4 does not ask for it | name the reuse in step 4, or add a row to proofs.md § 1 that asserts it |
| `single-app-asks` · 04 asks one question and waits | 0/3 | the run asks, but also lays out a proposed design | project.md § 2: ask only the question, no design, until answered |
| `billing-placement-question` · 06 drift prevented by a test in infra | 1/3 | the question-only row does not point to proofs.md § 4 | in SKILL.md, the question-only row names placement.md § 3 and proofs.md § 4 for "can it import the table" |
| `invoices-contract-first` · 02 shared contract for problem and version | 2/3 | — | read the failing trace first |
| `invoices-contract-first` · 07 page as a number with default 1 | 2/3 | — | read the failing trace first |
| `orders-drift` · 08 route test through app.handle | 2/3 | — | read the failing trace first |

## Future tests

- A `bff` case: the server function's `.validator()` composed from contract
  values (placement.md § 3 row 5).
- A breaking change to a contract in use: the run finds the consumers and
  asks before narrowing (shape.md § 6).
- A Zod 3.25 project: the contract imports `zod/v4` (project.md § 1, Which
  Zod).
- A client of an API we do not own: no contract, hand over to `zod`
  (placement.md § 1 row 4).
- `check_entry.py` unit cases: `./b.js` resolving to `b.ts`, comments,
  `.d.ts`, an import inside a string literal.
- Re-run at `--threshold 0.85`, the level the Drizzle and Elysia skills
  reached in the README's run of 2026-11-04.
