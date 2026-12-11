# Isolation and challenge

Two rules keep the factory from building the wrong thing well: no agent inherits another agent's context, and no claim enters the plan before an agent that did not make it has tried to prove it wrong.

## Isolation

| ID | Rule |
| --- | --- |
| `ISO-01` | **Every dispatch is fresh.** Use a named agent, never `fork`, and never pass the conversation. Name it with the plugin prefix (`tc96:architect`, `tc96:code-search`), because a target repository sees the agents only through the tc96 plugin; use the bare name only when the session's agent list shows it bare (the pack installed in the project). When neither name exists (`Agent type '…' not found`), dispatch `general-purpose` with the agent's frontmatter `model`, and make the brief's first `## Read` line the agent's definition file (`agents/<name>.md` of the tc96 plugin's install path, or of the pack): "your rules for this dispatch". Write the fallback and the file's path in `run.md`. |
| `ISO-02` | **A brief carries files, not conclusions.** It names the files to read and the issue's raw text, copied verbatim from the board. It never carries another agent's report, the orchestrator's hypothesis, a summary of a discussion or the answer you expect. |
| `ISO-03` | **One question per agent.** Two agents that answer the same question never see each other's answer. When their answers disagree, the disagreement is a claim to challenge, not something to average. |
| `ISO-04` | **Evidence travels as files.** When a later stage needs what an earlier one found, the orchestrator writes it to the run folder as facts with their source (`file:line`, a command and its output, a board record). The later agent reads the file and the sources, never the earlier agent's prose. |
| `ISO-05` | **The author is never the judge.** The agent that wrote an artifact (spec, code, report) never reviews or challenges it. A worker's self-check does not count as a review. |
| `ISO-06` | **The orchestrator holds the plan.** Only the orchestrator reads every report. It decides what becomes a claim, sends claims to be challenged, and builds the plan from what survived. |

## The brief

Every dispatch uses this shape. Anything outside it does not go in.

```markdown
## Goal
<one sentence: the question this agent answers or the artifact it produces>

## Read
- <absolute path> — <why>
- the issue, verbatim: <run folder>/issue.md

## Produce
<the artifact or the report, its path and its format>

## Prove yourself wrong
End your report with "## Where this may be wrong": what you could not read or search, every negative
result with the command that produced it, every timeout, and the strongest reason your own answer
could be false. A negative result with no command is not a result.
```

## The challenge

A claim is any sentence the plan depends on: what the issue asks, what exists, what does not exist, what a requirement means, that a defect is real.

1. After each stage that produces claims, write them to `<run folder>/claims.md`, numbered, each with its kind (`fact`, `negative`, `scope`, `requirement`, `finding`) and its source.
2. Dispatch `factory-challenger` with the claims and the paths it may read (`ISO-02`: no reasoning, no reports).
3. For a `negative` claim a contract row rests on, also send the same question to a second search agent of the same kind that never saw the first answer (`ISO-03`). A claim no row and no `blocking` question rests on is not challenged: it keeps its source and the architect verifies it at the source if the plan comes to rest on it (`FAC-16`).
4. Record each verdict next to its claim:
   - `refuted`: the claim is dropped or corrected from the evidence, and the correction is challenged again.
   - `holds`: the claim may enter the plan.
   - `unproven`: the claim becomes an open point for the person, never an assumption.
5. The plan, the contract and the spec cite only claims that hold or decisions the person wrote.

Batch: at most six claims per `factory-challenger` dispatch. A longer list is split across several challengers, sent in one message; each sees only its own claims. Thirteen claims in one dispatch ran out of turns before the report.

Budget: one challenge round per stage, plus one re-challenge for each correction. A correction refuted again is corrected once more from the challenger's evidence and marked `unproven`; it is never challenged a third time. A claim still unproven after that follows the decision policy (`contract-loop.md`): a premise with its risk, or a `blocking` question when a row's scope rests on it.

Cap per round: at most six `factory-challenger` dispatches (36 claims) and one second-search agent per area (`search.md` § 3). When the claims exceed it, challenge first those a `blocking` question, a `fails`, `missing` or `differs` row, or a bug's reproduction rests on; the rest keep their source and go to `claims.md` as `not challenged`, a premise by `POL-UNPROVEN`. The factory-challenger writes no file: the orchestrator copies each verdict and its evidence to `claims.md`.
