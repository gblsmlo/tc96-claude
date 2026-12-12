# Files

The roles never talk to each other: each one reads the files below and writes only its own. A file another role owns is read, never edited.

| File | Owner | Read by |
| --- | --- | --- |
| `prompt.md` | orchestrator | Planner |
| `spec.md` | Planner | everyone |
| `thresholds` | orchestrator, from the person | `gate.sh` |
| `calibration.md` | orchestrator, from the person | Evaluator |
| `log.md` | orchestrator | orchestrator |
| `sprints/<NN-feature>/contract.md` | Generator writes the proposal and its answers; Evaluator writes `## Evaluator review`; orchestrator writes `Status` and `## Settled` | Generator, Evaluator |
| `sprints/<NN-feature>/build.md` | Generator | Evaluator reads only `## How to run` |
| `sprints/<NN-feature>/evaluation-<n>.md` | Evaluator | Generator, orchestrator, `gate.sh` |
| `sprints/<NN-feature>/evidence/` | Evaluator | everyone |

`<NN-feature>` is the sprint number and the feature's name in kebab case (`01-shared-expenses`); `<n>` is the attempt, from 1.

## spec.md

```markdown
# <Product name>

## Vision
<one paragraph: who, the job it does for them, why it beats the alternative>

## Users
- <role>: <what they come to do>

## Product principles
1. <a rule a tester can check>

## Features

### F01 <name>
- **Why:** <who gains what>
- **Stories:**
  - As a <role> I can <action> so that <benefit>
- **Done when:**
  - <an outcome a person can watch in a browser>
- **Depends on:** <IDs, or none>

## Out of scope
- <what the product will not do, and why>

## Open questions
- <question> — assumed meanwhile: <assumption>
```

## contract.md

```markdown
# Sprint <NN>: <feature ID and name>

Status: proposed | agreed

## Stories and checks

### <story>
- C1 <what the tester does> → <what must be seen>
- C2 …

## Edge cases
- C<n> <the case> → <what must be seen>

## Out of this sprint
- <what is left, and which feature takes it>

## Evaluator review
Verdict: agreed | amend
- <amendment, with the spec line it traces to>

## Generator answer
- <amendment>: accepted | rejected, because <spec line>

## Settled
- <what the orchestrator decided after two rounds, and why>
```

## build.md

```markdown
# Sprint <NN>, attempt <n>

Directive: <refine | pivot | restore, then refine | first attempt>
Commit: <sha>

## How to run
1. <command> (<what it does>)
- URL: <url>
- Ports: <port per process>
- Test account: <where its values are, never the values themselves>
- Stop: <how to stop each process>

## Claims
- C1: <what the Generator believes it now does>

## Changed
<the folders-and-files tree, each file new or changed>

## Checks run
| Command | Time | Files | Tests | Passed | Failed | Skipped |
| --- | --- | --- | --- | --- | --- | --- |

## What I could not do
- <what, and why>
```

## evaluation-<n>.md

~~~markdown
# Sprint <NN>, attempt <n>: evaluation

## Contract checks
| Check | Result | Proof |
| --- | --- | --- |
| C1 | pass | `<spec file> › C1 …` |
| C2 | pass (carried from attempt 1, files unchanged) | `evaluation-1.md` › C2 |

## Findings
### E1 <title>
- Severity: blocker | major | minor
- Criterion: <ID>
- Steps: <numbered steps>
- Expected: <…>
- Actual: <…>
- Evidence: `evidence/<file>` or the log excerpt, verbatim

## Scores
- functionality: <score> — <findings and checks behind it>
- fidelity: …
- ux: …
- robustness: …
- architecture: …

```scores
checks_passed=<n>
checks_total=<n>
functionality=<0-10>
fidelity=<0-10>
ux=<0-10>
robustness=<0-10>
architecture=<0-10>
```

## Not tested
- <what, and why>
~~~

The `scores` block is the only part `gate.sh` reads: one `key=integer` per line, every criterion of `thresholds` present. A missing key fails the gate.

## thresholds

One `criterion=minimum` per line; `#` starts a comment. The run's copy starts from `scripts/thresholds.default` and is the person's to tune.

## calibration.md

```markdown
## <date>, sprint <NN>, finding <E-id>
- What was found: <…>
- Evaluator's score: <criterion> <score>
- The person's score: <criterion> <score>
- Why: <the person's words>
```

## log.md

```markdown
# fullstack-<slug>

Session: <id>
Branch: fullstack/<slug>

## Sprints
| Sprint | Attempt | Commit | Total | Verdict | Directive given |
| --- | --- | --- | --- | --- | --- |

## Dispatches
- <time> <role> <mode> <sprint/attempt> → <file written>

## Handoff
- Now: <sprint, attempt, step>
- Last gate: <its output, verbatim>
- Next: <the next dispatch>
```
