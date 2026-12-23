---
title: Evidence
kind: foundation
version: 1.0.0
description: "What proves the cause of a bug or of a slowness: proof and counterproof, which kind of evidence fits which claim, where it is kept, and the independent reader who tries to disprove it before the word proven is used. Read before reporting a cause as proven. Defines EVID-*."
origin: tc96-claude
local-changes: []
defines: EVID
aliases:
  - proof
  - counterproof
  - evidence folder
---
# Evidence

Whoever looks for a cause is the worst judge of having found it. This
foundation says what is shown, what is kept, and who decides.

## 1. Proof and counterproof

| Word | Means | Example |
|---|---|---|
| Claim | one sentence that can be false: this line causes this symptom | "`orders.ts:9` passes text as a number, so the total is joined and not added" |
| Proof | the symptom, seen with the cause in place | the total shows `010.0020.00` |
| Counterproof | the same observation with only the cause removed, and the symptom is gone | the total shows `30` |
| Return | the cause put back, and the symptom is back | the total shows `010.0020.00` again |
| Judge | a reader who did not make the claim and tries to disprove it | a fresh context that gets the claim and the evidence, not the reasoning |

## 2. Which evidence fits the claim

The first row that applies; more than one kind only when the claim has more
than one part.

| The claim is about | Evidence | Not enough alone |
|---|---|---|
| a value, a rule, a calculation | output of a test or a script | a screenshot of the wrong value |
| an exception | the message with its stack, at the source line | the sentence "it throws" |
| what was sent or answered | the request and the response, status and body | the message on the screen |
| how something looks | a screenshot before and one after | the page's text |
| speed | the measurement, repeated, with the amount of data | one run; a recording |
| order in time: a flicker, a race, a freeze | a trace or a video, or the log with its times | one screenshot |

## 3. Rules (`EVID-*`)

- **`EVID-01` Proof and counterproof come in pairs.** A cause is shown by the
  symptom with it, the same observation without it, and the symptom again when
  it returns. The two sides differ in the cause and in nothing else. Why: a
  symptom that only went away may have gone by chance, or by another change. A
  test that was red on the old code and green on the fix is such a pair.
- **`EVID-02` Evidence is the output itself, kept when it is seen.** What the
  command, the console or the page returned is saved with the command that
  repeats it and the revision of the code; a summary written later is not
  evidence. Why: a summary already holds the conclusion.
- **`EVID-03` The kind follows the claim**, as § 2 says. Why: a picture of a
  wrong number shows that it is wrong, not where it became wrong.
- **`EVID-04` Evidence stays on the machine.** It is kept outside the
  repository, readable by its owner only, with secrets masked, and is attached
  or sent only when the person asks. A screenshot and a video cannot be masked:
  someone looks at them before they are shared. Why: a page and a response
  carry personal data.
- **`EVID-05` "Proven" is the judge's word.** A cause is reported as proven
  only when a judge tried to disprove it and it held. Refuted: the search goes
  on. Not decided, or no judge available: it is reported as probable, with what
  is missing. Why: whoever built the argument reads the evidence through it.
- **`EVID-06` The judge sees for themselves.** The judge gets the claim, the
  evidence and the code, never the reasoning, and makes at least one
  observation of their own: repeats the command, or compares the two sides. Why:
  a file shows what was saved, not that it happens.
- **`EVID-07` What speaks against the claim is kept too**, and reported. Why:
  a folder with only what agrees proves the choice, not the cause.

## 4. When it does not apply

- Facts with no claim about a cause: the source of each fact is enough.
- A symptom that was not reproduced: there is nothing to judge.
- A finding of a review that names a broken rule and its line: the review's own
  rules decide.

## 5. History

Each entry says what changed and what a project must change to follow it.

### 1.0.0

First version: proof, counterproof, what is kept and who judges.

#### What a project must change

1. Nothing in code or docs. The skills that look for causes follow it.
