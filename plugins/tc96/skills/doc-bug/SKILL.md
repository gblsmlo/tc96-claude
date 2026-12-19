---
name: doc-bug
description: Writes a bug report from the reporter's facts: title, steps, expected vs actual, environment, severity, verbatim evidence, gaps marked. Does not reproduce or diagnose. Not for new behavior (doc-story) or the fix (doc-tasks).
model: haiku
effort: medium
argument-hint: "<the decided content, the input files, and the target path or inline>"
when_to_use: "Invoke it with the request as the arguments (what was decided, the input files to read, the target path or inline): it runs in this conversation. If it returns outcome blocked, relay its questions to the person and do not write the document another way."
tags:
  - skill
  - design-docs
  - bug
rules:
  - DD-CORE
---

# doc-bug

Writes a bug report from facts the reporter already has: a specific title, numbered steps, expected and actual result, environment, severity and priority as separate fields, verbatim evidence and a workaround, as a tracker-ready body or a file. It is a writer: it reads only the request, the files the request names (a log, a transcript, a screenshot) and the template, and never runs the steps, opens the code or guesses a cause (`DD-CORE-01`, `DD-CORE-02`).

## Request

$ARGUMENTS

This skill runs in the current conversation. If the request above is empty, take the decided content, the input files and the target from the conversation; if any of them is missing, return `blocked` and ask for it.

## References

| File | Holds | Read at |
| --- | --- | --- |
| [template.md](references/template.md) | the report fields and body to copy | step 2 |
| [../../docs/design-docs/writing-contract.md](../../docs/design-docs/writing-contract.md) | gaps (§3), the return block (§5) | step 4 |
| project `docs/foundations/` and `docs/stack/` | the rules in force for the prefixes in `rules:`; the plugin note is the fallback | before the first step |

## When this skill stops or hands over

A bug report answers one question: what fails, where, and how does someone else see it fail? One defect per report: two failures with different steps are two reports.

| Case | Do |
| --- | --- |
| The anchor is missing: no actual or expected result ("it's broken") (`DD-CORE-06`) | Return `blocked` with "what did you see, and what did you expect to see?" and write nothing. |
| Behavior that never existed and is wanted | `doc-story`. |
| The steps to fix it | `doc-tasks`. |
| The project's doc for a prefix in `rules:` has another major version, or lists the rule in `local-changes` | Follow the project and report the difference. |

## Steps

1. **Sort the input.** Sort the reporter's words into: actual result, expected result, steps, environment (version or build, OS, browser, device, account or role, data), frequency, impact, evidence, workaround. Paraphrase the prose; copy evidence (errors, logs, stack traces, IDs) verbatim.
2. **Write.** Copy the template from "Body" down and apply:

   | # | Rule | Why |
   | --- | --- | --- |
   | 1 | Title: `<what fails> when <condition>`, specific enough to find among a hundred bugs; never "X is broken" | the title is the search key |
   | 2 | Steps are numbered, one action each, starting from a state someone else can reach; a step the input skipped is a gap with `decides: reporter` | a report nobody can reproduce gets closed |
   | 3 | Expected and actual are separate and observable; expected comes from the input, never from what you think the product should do | the gap between them is the bug (`DD-CORE-03`) |
   | 4 | Unchanged behavior lists what must keep working, from the input; delete the section when the input names none | it is the regression guard of the fix |
   | 5 | Severity is technical impact, priority is urgency; copy what the input gives. A severity read from the stated impact is `(proposed)`; priority is never proposed, it is the triager's | the two answer different people |
   | 6 | Evidence is verbatim and trimmed to the relevant lines; secrets, tokens and personal data are masked | the reader needs the signal, not the dump |
   | 7 | No cause, no fix, no file blamed: a hypothesis the reporter states goes under Notes as `(hypothesis)` | the writer does not investigate (`DD-CORE-02`) |

3. **Check.**

   | Check | Passes when |
   | --- | --- |
   | One defect | one defect; the title names what fails and when |
   | Reproducible | numbered steps, expected and actual present (or gaps) |
   | Environment | lists only what the input gave; the rest is a gap or omitted |
   | Fields | severity and priority are separate; priority is not invented |
   | No diagnosis | no cause or fix asserted; secrets masked |
   | Gaps | every gap is inline and again under Open questions; no bracketed hint survived |

## Report

Return the block of the writing contract § 5, then every gap and `(proposed)` item. With no path named, the body goes inline, ready to paste.

*"Customers on Safari can't approve quotes — the button does nothing. Chrome is fine. Console shows `TypeError: crypto.randomUUID is not a function`. Started after Tuesday's deploy. It's blocking 3 big deals."* Title: "Approve button does nothing on Safari". Environment: Safari `[GAP: which version and OS? — decides: reporter]`; Chrome works. Steps: 1. Open a quote link in Safari. 2. Click Approve. Expected: the quote is marked approved. Actual: nothing happens; the console shows the error, verbatim. Unchanged: approval on Chrome. Frequency: `[GAP: every time? — decides: reporter]`. Severity: `(proposed) critical — approval is impossible for Safari users`. Priority: `untriaged`. Notes: "started after Tuesday's deploy" (reporter). Outcome `partial`.
