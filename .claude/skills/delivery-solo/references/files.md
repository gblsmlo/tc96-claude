# Files

The solo and the orchestrator talk only through the files below. Each one reads everything and writes only its own. A file the other owns is read, never edited.

| File | Owner | Read by |
| --- | --- | --- |
| `issue.md` | orchestrator | solo |
| `facts.md` | solo (`plan`) | orchestrator, solo (`build`) |
| `contract.md` | solo (`plan`) writes everything but the `Approved` line; orchestrator writes the `Approved` line, right under the title, once the person approves | everyone |
| `build.md` | solo (`build`) | orchestrator |
| `proof.md` | orchestrator | the person, solo (`build`, from attempt 2) |
| `log.md` | orchestrator | orchestrator |
| `<repo>/.specs/calibration.md` | orchestrator, from the person | `delivery-group`'s tester |
| `<repo>/.specs/harness-history.jsonl` | orchestrator | the person |

The run folder is `<repo>/.specs/<board_id>/`, outside git. The board id is the issue's key as the board shows it (`ST-67`, `135`). `<n>` is the attempt, from 1.

## issue.md

~~~markdown
# <board_id>: <title>
Source: <the issue's link>
Kind: feature | task | bug

## Text
<the issue's body, verbatim, then each comment verbatim with author and date>
~~~

## facts.md

~~~markdown
# Facts: <board_id>

## Escalation
<only when a condition was crossed: which, with its evidence; otherwise this section is left out>

## Context
- Kind: feature | task | bug
- Target: <repository or domain>; the person's checkout: <branch, uncommitted work or none>
- Areas in play: <folders by name>
- How to check: <scoped test, type check, lint and boundary commands, each with its source>; CI requires: <…>
- How to start and smoke-check the stack: <commands with their sources, none started>
- Earlier work: <issue, PR or decision, one line each with its link; none>
- Bug report (a bug only): expected: … · actual: … · steps: … · environment: … · last version that worked: … (each verbatim or `missing`)

## What exists
- <what the issue asks> — `exists` | `partial` | `missing` | `differs` | `fails` | `not run`: <the fact>. Source: `<file:line>` or `<command>` → `<output>`

## Could not read
- <what, and why>

## Where this may be wrong
- <the strongest reason each answer could be false>
~~~

## contract.md

~~~markdown
# <board_id>: <title>
Approved: <date> — "<the person's words>"
Kind: feature | task | bug

## Principles
<3 to 5 rules a tester can check; only when a person-facing flow changes; taken from the repository's own documents when they state them; otherwise this section is left out>

## Rows
### F1 <feature name>
| # | Asked | Delivery | Done when | Decision |
| --- | --- | --- | --- | --- |
| R1 | "<the issue's words>" | <what will exist> | <a page, a request, a command's output> | <the person's words, or why decided alone> |

## Checks
### R1 <the row's Delivery>
- C1 [R1] <what is done> → <what must be seen>
- C2 [R1] <an edge case> → <what must be seen>

## Proposed rows
- R<m> (proposed) <row>; no `- C<n>` line until the person keeps it

## Questions
1. <question> — recommendation: <…>

## Out of scope
- <what, and where it goes instead>

## Proposed issues
- <debt or failing behavior that no row asks to change>

## Design notes from the issue
- "<a quoted technical statement of the issue>"

## Rests on
- <each claim a row or a question stands on> — `facts.md`: <source>
~~~

Before the approval the `Approved` line is absent: the solo writes the file without it, and the orchestrator adds it. There is no `Version:` line. One feature heading, `### F1`; no `## Tester review`, no `## Planner answer`. A row marked `(proposed)` is not delivered until the person keeps it, and carries no `- C<n>` line meanwhile: `coverage.sh` and `proof.sh` read check lines under `## Checks` only. When kept, the row moves into `## Rows`, loses the mark and gets its approval words in `Decision`, and its checks go into `## Checks`; the solo does this in a second `plan` dispatch before the approval.

## build.md

~~~markdown
# Build: <board_id>, attempt <n>
Directive: <refine | pivot | restore, then refine | first attempt>
Commit: <sha>
Tests commit: <sha>

## How to run
1. <command> (<what it does>)
- URL: <url>
- Ports: <port per process>
- Test account: <where its values are, never the values themselves>
- Stop: <how to stop each process>

## Claims
- C1: <what the solo believes it now does>

## Changed
<the folders-and-files tree, each file new or changed>

## Checks run
| Command | Time | Files | Tests | Passed | Failed | Skipped |
| --- | --- | --- | --- | --- | --- | --- |

## Tests changed after the tests commit
- <file>: <reason> (empty when none)

## What I could not do
- <what, and why>
~~~

## proof.md

~~~markdown
# Proof: <board_id>

## Attempt <n>
Commit: <sha>

### `bash <skill>/scripts/proof.sh <repo root>/.specs/<board_id> <tests commit>`
Exit: <code>
```
<its output, verbatim>
```

### `<each scoped check command, one per call>`
Exit: <code>
```
<its output, verbatim>
```

Red checks: <the C ids that failed, or none>
Directive for the next attempt: <refine | pivot | restore, then refine | none: green>
~~~

The orchestrator copies each command's output as it came. It never trims a failure.

## log.md

~~~markdown
# <board_id>

Session: <id>
Skill: delivery-solo
Branch: <board_id>

## Parts
- <each switch (`--continue-agent`, `--attempts N`) on or off, and why>

## Person
- <date>: "<their words>"

## Board
- <date>: <every write: the comment, the status, the issue body, the link>

## Attempts
| Attempt | Commit | Red checks | Directive given |
| --- | --- | --- | --- |

## Dispatches
- <time> solo <mode> <attempt> → <file written>

## Changes after stop 1
- <a row or check dropped, changed or added, with the person's words; none>

## Escalation
- <the condition that held, the date, who reported it; none>

## Handoff
- Now: <stage, attempt, step>
- Last proof: <its output, verbatim>
- Next: <the next dispatch>
~~~
