# Product gate rows

`product-gate` judges the rows of § Every phase and of the phase it was given. Each row cites the `PROD-*` rule it tests; the text of the rule is in [SKILL.md](../SKILL.md). Paths are relative to the product folder `docs/product/<slug>/`.

## Contents

1. Every phase
2. `problem`
3. `market`
4. `fit`
5. `metrics`
6. `risk`
7. `plan`
8. `learn`

## 1. Every phase

| Row | Passes when | How |
| --- | --- | --- |
| ALL1 | The check script exits 0 | `python3 ${CLAUDE_SKILL_DIR}/../product-pipeline/scripts/check_product.py <product folder>`; each printed line is one failure |
| ALL2 | Each source of the phase's document says what the document claims (`PROD-02`) | open every source; more than ten: the ones the conclusion rests on, and list the others as not opened. A source that does not open is a failure of its claim only when the document does not say `unverified` |
| ALL3 | Everything the document takes as true without `E2` or `E3` evidence is in `hypotheses.md` (`PROD-08`) | read the document sentence by sentence against the table |
| ALL4 | No personal data of a customer (`PROD-14`) | read; grep for e-mail and phone patterns |

## 2. `problem`

| Row | Passes when | How |
| --- | --- | --- |
| PB1 | The problem says who, how often and at what cost, and names no solution (`PROD-01`) | read § Problem; remove the product from the sentence and see if it still stands |
| PB2 | At least one piece of evidence is `E1` or higher and comes from the segment named, not from the team (`PROD-02`) | read § Evidence and open its source |
| PB3 | § Against shows a real search for contrary evidence | read what was searched and what it returned |

## 3. `market`

| Row | Passes when | How |
| --- | --- | --- |
| MK1 | The alternatives are the ones a buyer would find (`PROD-04`) | run one web search of your own for the task; a prominent product missing from the table is a failure |
| MK2 | The benchmark compares every alternative on the same task and the same criteria | read § Benchmark; an empty cell without `unverified` is a failure |
| MK3 | Each gap rests on a complaint or on data of users, not on the writer's view | open the source of each `G-n` |
| MK4 | Each negative claim survives a search of your own (`PROD-03`) | search with words different from the two quoted; also look for a negative in the text that is missing from the table |
| MK5 | The size can be recomputed and each factor has a source | redo the arithmetic |
| MK6 | The themes are what the reviews say, not what the writer hoped (`PROD-15`) | read again the reviews of two apps, `python3 ${CLAUDE_SKILL_DIR}/../product-pipeline/scripts/store_reviews.py --country <country> <link>...`; a frequent complaint missing from § Themes, or a count that does not match, is a failure |
| MK7 | Each opportunity follows from its theme and touches the problem of `problem.md`; a stronger theme outside it was reported | compare § Opportunities, § Themes and `problem.md` |
| MK8 | "Not applicable" in `reviews.md` holds | search for a similar app with your own words; no such line, the row passes |

## 4. `fit`

| Row | Passes when | How |
| --- | --- | --- |
| FT1 | The value answers the problem of `problem.md` for the same segment | compare the two |
| FT2 | The differentiator closes the gap it cites, and no alternative of the benchmark already does (`PROD-05`) | compare with § Gaps and § Benchmark |
| FT3 | Each factor of the score has a source, and the confidence is no higher than its weakest evidence allows: `E0` 20%, `E1` 50%, `E2` 80% (`PROD-02`) | recompute the score |

## 5. `metrics`

| Row | Passes when | How |
| --- | --- | --- |
| MT1 | The main metric measures the pain of `problem.md` getting smaller, not activity (page views, sign-ups) | ask whether it can rise while the pain stays |
| MT2 | The baseline was measured, and its source shows it (`PROD-06`) | open the source |
| MT3 | The stop threshold sits between the baseline and the target, and would be reached if the main hypothesis were false (`PROD-07`) | compare the three numbers |
| MT4 | The guardrails cover the harm the product can do | name the likeliest harm and look for its guardrail |
| MT5 | The person approved the numbers (`PROD-13`) | a `P-n` in `state.md` with the same numbers |

## 6. `risk`

| Row | Passes when | How |
| --- | --- | --- |
| RK1 | The pre-mortem covers value, usability, feasibility and business | read § Risks by type |
| RK2 | Every high risk has a mitigation that lowers it, not a promise to watch it | read each |
| RK3 | Each critical hypothesis has a test result that could have come out negative, or a `P-n` accepts it (`PROD-09`) | read `hypotheses.md` and open the result |
| RK4 | No likely cause of failure is missing | write your own three reasons before reading § Pre-mortem, then compare |

## 7. `plan`

| Row | Passes when | How |
| --- | --- | --- |
| PL1 | Each item of the scope tests an `H-n` or is expected by default in `market.md` | read § Scope |
| PL2 | The rollback can be done by its owner, and its trigger is a number of `metrics.md` (`PROD-10`) | read § Rollback |
| PL3 | Each metric and guardrail of `metrics.md` can be read at a checkpoint, and the briefing records it | compare the three files |
| PL4 | `briefing.md` stands alone | read it first, before any other file, and list what a builder would have to ask |

## 8. `learn`

| Row | Passes when | How |
| --- | --- | --- |
| LN1 | The decision compares the reading with the target approved before the build (`PROD-07`) | compare with `metrics.md` and `git log -p -- <metrics.md>` |
| LN2 | On a miss, the hypothesis named explains it better than the rival, and the reopened phase is where it was born (`PROD-11`) | read § Cause and `hypotheses.md` |
| LN3 | The recommendation follows from the numbers: a reading past the stop threshold is not `continue` | compare |
| LN4 | Every hypothesis has a verdict with evidence | read § Hypotheses against `hypotheses.md` |
