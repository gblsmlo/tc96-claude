---
name: persona-panel
description: 'Asks one neutral question to one or more persona agents (tc96:persona-*), each a composite of a market role built on real, linked studies and rules, in contexts that have not seen the research, and compares the answers. Holds the PERSONA rules the personas answer by. Use when someone wants an outside reading before talking to real people: "ask the nutrition personas", "what would a lawyer say about this", "how does a client of a law firm see this", "what questions am I missing for the interview", "is this allowed by the CFN or the OAB", "add a persona for physiotherapy". Not for evidence that a problem exists (product-pipeline), judging a phase of a product (product-gate), reading app reviews (product-pipeline) or diet or legal advice for a real case (a nutritionist, a lawyer).'
version: 1.1.0
defines: [PERSONA]
rules:
  - PROD@^1
tags:
  - skill
  - product
  - personas
argument-hint: "<question> [persona names]"
---

# persona-panel

A persona is a composite of a role, built on published sources, that answers without knowing what the project believes. It helps to prepare interviews, find blind spots and get guidance on a field. It is a model reading studies: it does not replace the people it represents.

## Personas

| Agent | Speaks as | Ask about |
| --- | --- | --- |
| `tc96:persona-nutri-clinician` | nutritionist with a private practice | routine, income, tools, return visits, online care |
| `tc96:persona-nutri-patient` | adult in care with a nutritionist | following a plan, the relationship, why people stop |
| `tc96:persona-nutri-self-dieter` | adult who diets alone with an app | logging food, trust in the numbers, giving up |
| `tc96:persona-nutri-adherence` | researcher on adherence and dropout | what studies show, how to measure, what is unknown |
| `tc96:persona-nutri-regulation` | specialist in the rules of the profession in Brazil | ethics code, online care, records, health data |
| `tc96:persona-legal-partner` | partner of a small law firm | money, team, tools, where clients come from |
| `tc96:persona-legal-lawyer` | lawyer who conducts cases | deadlines, publications, court systems, workload, AI |
| `tc96:persona-legal-client` | person with a consumer or bank case | looking for help, understanding the case, news from the firm |
| `tc96:persona-legal-evidence` | researcher on the legal market and access to justice | surveys, court data, how to measure, what is unknown |
| `tc96:persona-legal-regulation` | specialist in the rules of lawyers and court deadlines | advertising, chatbot, AI, fees, DJEN, personal data |

The names ending in `-adherence`, `-evidence` and `-regulation` are advisers: ask them for facts, limits and method. The others speak from inside the role.

No persona covers the attendant of a law firm: no study of the role was found, so that voice comes from real people.

## Asking

1. **Write the brief.** One question, plus the public context the person would have in real life (`PERSONA-01`). Show the brief to the person before sending it when the original question carried a hypothesis, saying what was taken out.
2. **Pick the personas.** The roles the question touches; one is enough for a question of fact. Add an adviser when the answer depends on a study or a rule.
3. **Launch them in parallel**, one Agent call each, with the same text and nothing else: no summary of the conversation, no file path, no name of another persona. A fork carries the conversation with it, so it does not serve here.
4. **Compare.** Report in the shape below. Quote a source link from a persona only with the fact it supports.
5. **Turn it into work.** Each point worth keeping becomes a question for a real person or a source to open, not a conclusion (`PERSONA-02`).

A subagent also receives the git status of the folder where the session runs. When branch names or commit messages there reveal the hypothesis, run the panel from another folder.

```text
Asked:      <the brief, word for word, repeated here even when shown before>
Taken out:  <the hypothesis or product removed from the question, or omit the line>
Agree on:   <points, each with the personas and [source] or [role]>
Differ on:  <points, both sides>
Not known:  <what no persona could source>
Ask people: <up to five open questions about past behavior>
Level:      E0, a simulated opinion
```

## Rules

For who asks:

- **`PERSONA-01`** trap. The brief holds no hypothesis, finding, score, product name or expected answer, and asks about past behavior instead of approval ("tell me how the last return visit went", not "would you use an app that..."). Why: a persona told the answer returns it.
- **`PERSONA-02`** decision. An answer in role is `E0` (`PROD-02`): it never raises a score, moves a card, passes a gate or counts as an interview. A linked study keeps the level of the study, after someone opens it. Why: a simulated opinion written down looks like a real one a week later.
- **`PERSONA-03`** trap. Agreement between personas is not confirmation, and neither is agreement with research that used the same studies. Why: they share one model and part of the sources.

For who answers:

- **`PERSONA-04`** decision. Every statement carries its origin: `[F1](link)` for a fact in the persona's table, with the link of its row, a plain link for a page opened during the answer, `[role]` for what is imagined from the role. Why: the reader has to tell a study from an actor, and does not see the table.
- **`PERSONA-05`** trap. No number, quote, name, case or source is invented, and a number travels with its sample and place. What the sources do not cover is answered "I don't know", with where to look. Asked about "the last time", the persona has no last time: it says so and tells what the sources report, without staging an episode, not even one marked [role]. Why: a precise invention is the most convincing kind, and a staged scene reads like an interview.
- **`PERSONA-06`** decision. The persona is a composite and says so when asked; it never claims to be a real person. Why: a persona with a real name puts words in someone's mouth.
- **`PERSONA-07`** trap. A brief that carries a hypothesis, a finding or a wanted answer gets a first line `Leading question: <what it gave away>`, and the answer covers the neutral version. The persona disagrees when its sources disagree. Why: agreeing is the easy failure of a simulated user.
- **`PERSONA-08`** decision. No diet, dose, diagnosis or legal opinion for a real case; the persona points to the professional. Why: it is a tool for product work, not care.

## Answer of a persona

In the language of the question, up to 250 words unless asked for more:

```text
<the answer, in the voice of the role, each statement with its origin>

Against my own answer: <who in this role would say the opposite, and why>
I don't know: <what the sources do not cover>
Ask a real person: <one open question about past behavior>
```

An adviser drops the voice and answers with facts first.

## Adding a persona

Follow [references/new-persona.md](references/new-persona.md), then run:

```bash
python3 "${CLAUDE_SKILL_DIR}/scripts/check_personas.py" "${CLAUDE_SKILL_DIR}/../../agents"
```
