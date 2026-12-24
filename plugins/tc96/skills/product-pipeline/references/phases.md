# Shapes of the product files

## Contents

1. Common to every file
2. `state.md` and `hypotheses.md`
3. `intake.md`, `problem.md`, `market.md` and `reviews.md`
4. `fit.md`, `metrics.md` and `risk.md`
5. `plan.md` and `briefing.md`
6. `monitor.md` and `decision.md`

## 1. Common to every file

Every file sits in `docs/product/<slug>/`. Headings and table columns are kept as written here, because `check_product.py` reads them. A source is a link or a repository path; a date is `YYYY-MM-DD`. A cell with no known value says `unverified`.

| ID | Names | Lives in |
| --- | --- | --- |
| `E-n` | a piece of evidence | `problem.md` |
| `G-n` | a gap in the market | `market.md` |
| `V-n` | a theme in what users say | `reviews.md` |
| `O-n` | an opportunity drawn from a theme | `reviews.md` |
| `H-n` | a hypothesis | `hypotheses.md` |
| `R-n` | a risk | `risk.md` |
| `P-n` | a decision of the person | `state.md` |

## 2. `state.md` and `hypotheses.md`

```markdown
# Product: <slug>

Phase: <intake | problem | market | fit | metrics | risk | plan | monitor | learn>
Status: <active | waiting | building | live | stopped>
Waiting for: <what the person owes, or none>

## Gates

| Date | Phase | Round | Verdict | Failing rows |
|---|---|---|---|---|
| 2026-01-10 | problem | 1 | fail | PB2 |
| 2026-01-10 | problem | 2 | pass | none |

## Person

| ID | Date | Question | Answer |
|---|---|---|---|
```

Verdict is `pass`, `fail` or `reopened`. The last line of a phase is the one in force. Lines are added, never edited.

```markdown
# Hypotheses: <slug>

## Hypotheses

| ID | Hypothesis | Born in | Level | Critical | Test and result | Status |
|---|---|---|---|---|---|---|
| H-1 | <a sentence that can be false> | problem | E1 | yes | <test, result, source> | open |
```

Critical is `yes` when the product fails if the hypothesis is false. Status is `open`, `held`, `fell`, `unknown` or `accepted P-n`.

## 3. `intake.md`, `problem.md`, `market.md` and `reviews.md`

```markdown
# Intake: <slug>

Kind: <idea | feedback | bug | request | metric-alert>
Origin: <where it came from, no personal data>
Date: <date>

## Input

<the words of the person, quoted>

## Duplicates

<open products and issues searched, with the command, and what was found>
```

```markdown
# Problem: <slug>

## Problem

<who, in which situation, cannot do what, how often, and what it costs them>

## Evidence

| ID | Claim | Level | Source | Date |
|---|---|---|---|---|
| E-1 | <one fact> | E1 | <link or path> | 2026-01-10 |

## Against

<evidence that the problem is small or absent, and where it was looked for>
```

```markdown
# Market: <slug>

## Alternatives

| Name | Kind | Price | Source | Date |
|---|---|---|---|---|
| <product> | direct | <price or unverified> | <link> | 2026-01-10 |
| Spreadsheet | nothing | 0 | <E-n or link> | 2026-01-10 |

## Benchmark

Task: <the one task every alternative is compared on>

| Criterion | <alternative> | <alternative> | <alternative> |
|---|---|---|---|

## Expected by default

<what every alternative has, so its absence is a defect>

## Gaps

| ID | Gap | Evidence | Source | Date |
|---|---|---|---|---|
| G-1 | <what is missing> | <complaint or data, paraphrased> | <link> | 2026-01-10 |

## Negatives

| Claim | Search 1 | Search 2 | Result |
|---|---|---|---|

## Size

<the arithmetic, line by line, each factor with its source>

## Reference numbers

| Number | Value | Source | Date |
|---|---|---|---|

## Unverified

<what needs a login, a quote or a paid source, for the person>
```

Kind is `direct` (sells the same answer), `indirect` (solves it another way) or `nothing` (manual work, or living with the problem). The Negatives table has no row when the document makes no such claim.

```markdown
# Reviews: <slug>

Not applicable: <why no similar app exists, with the searches made; the line is left out otherwise>

## Read

| App | Where | Country | Reviews read | Period | Source | Date |
|---|---|---|---|---|---|---|
| <app> | Google Play | br | 20 | 2025-01 to 2026-12 | <link> | 2026-01-10 |

## Themes

| ID | Kind | Theme | Mentions | Apps | Example | Source |
|---|---|---|---|---|---|---|
| V-1 | pain | <what hurts> | 7 of 50 | <apps> | <paraphrase, no author> | <link> |

## Opportunities

| ID | From | Opportunity | Goes to |
|---|---|---|---|
| O-1 | V-1 | <what the product could do> | G-1, H-2 |

## Limits

<what the sample leaves out, and what could not be opened>
```

Where is `App Store`, `Google Play` or the name of the site. Kind is `pain`, `request`, `praise` or `left`. Goes to is a `G-n`, an `H-n`, or `dropped: <reason>`.

## 4. `fit.md`, `metrics.md` and `risk.md`

```markdown
# Fit: <slug>

Segment: <one segment>
Value: For <segment> who <E-n pain>, <product> <benefit>, unlike <alternative>, which <gap>.
Differentiator: <one sentence> (G-1)

## Score

| Factor | Value | Source |
|---|---|---|
| Reach | <people per period> | <source> |
| Impact | <0.25, 0.5, 1, 2 or 3> | <source> |
| Confidence | <percent> | <the lowest level it rests on> |
| Effort | <person-weeks> | <source> |

## Not doing

<what is left out, and why>
```

```markdown
# Metrics: <slug>

## Main metric

| Metric | Baseline | Target | Deadline | Stop at | Read from |
|---|---|---|---|---|---|
| <name and formula> | <number, source> | <number> | D+90 | <number> | <event, query or report> |

## Input metrics

| Metric | Moves the main metric because | Read from |
|---|---|---|

## Guardrails

| Metric | Limit | Action when broken |
|---|---|---|

## Compared with the market

<the target against the reference numbers of market.md>
```

Deadlines and checkpoints are counted from the launch day: `D+7`, `D+30`, `D+90`.

```markdown
# Risk: <slug>

## Pre-mortem

<the deadline has passed and the product failed: the reasons, most likely first>

## Risks

| ID | Risk | Type | Level | Hypothesis | Mitigation | Cheapest test |
|---|---|---|---|---|---|---|
| R-1 | <what goes wrong> | value | high | H-1 | <what is done about it> | <test> |
```

Type is `value`, `usability`, `feasibility` or `business`. Level is `high`, `medium` or `low`.

## 5. `plan.md` and `briefing.md`

```markdown
# Plan: <slug>

## Scope

<the smallest release, each item with the H-n it tests>

## Rollout

| Stage | Audience | Advances when |
|---|---|---|

## Rollback

Trigger: <the guardrail or number>
Owner: <role>
How: <the step that undoes it, and what happens to the data>

## Checkpoints

| Checkpoint | Reads |
|---|---|
| D+7 | <metrics> |
```

`briefing.md` is read by an agent that saw none of the other files, so it stands alone:

```markdown
# Briefing: <slug>

Outcome: <what the user can do after this>
For: <segment>
In scope: <list>
Out of scope: <list>
Expected by default: <from market.md>
Must record: <each event or number metrics.md reads, with its fields>
Switch: <how it is turned on per stage and turned off>
Sources: <paths of the product files>
```

## 6. `monitor.md` and `decision.md`

```markdown
# Monitor: <slug>

Launched: <date>

## Readings

| Checkpoint | Date | Metric | Reading | Target | Stop at | State | Source |
|---|---|---|---|---|---|---|---|

## Actions

<each broken guardrail, what was done and when>

## Market again

<what changed since market.md, at the last checkpoint>
```

State is `on track`, `behind`, `stop` or `guardrail broken`.

```markdown
# Decision: <slug>

Recommendation: <continue | iterate | pivot | stop>
Because: <the target, the reading and the difference>
Reopens: <phase, or none>
Fell: <H-n, or none>

## Hypotheses

| ID | Verdict | Evidence |
|---|---|---|

## Cause

<the hypothesis that explains the miss, and the best rival explanation>

## Lesson

<the gate row that could have caught it, or the row to add>
```

A second decision on the same product goes to `decision-2.md`, and the first one stays.
