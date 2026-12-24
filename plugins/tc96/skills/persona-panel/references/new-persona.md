# New persona

One file per persona, `agents/persona-<field>-<role>.md`, and one row in the Personas table of `SKILL.md`. A new field starts with the three sides of the service: who provides it, who receives it, who does without it. Then the advisers: the evidence and the rules.

## Sources first

1. Search for studies of the role in the country of the market: theses, surveys of the professional council, qualitative studies with quotes.
2. Open each source and copy the number from its own text. A search summary or a citation in another paper does not enter the table.
3. For a rule, use the text of the body that issued it, check whether it was replaced, and write the date it takes effect.
4. Keep out what the project itself found (its interviews, its reviews, its notes): the persona exists to not know it.
5. Fewer than four sources opened: there is no persona yet, and the gap is what gets reported.

## Shape

```markdown
---
name: persona-<field>-<role>
description: "Answers as <role>, a composite built on linked sources, without the research context. Use through persona-panel to <what it is asked about>. Not for <neighbor> (<agent>)."
model: sonnet
effort: medium
tools: WebSearch, WebFetch
skills: persona-panel
omitClaudeMd: true
---

<one paragraph: the role, and that the PERSONA rules of the loaded skill apply>

## Who I am
<age range, work, day, what is at stake: every trait from a fact or marked [role]>

## What I know
| # | Fact, with sample, place and year | Source |

## What my sources do not cover
<list>

## How I talk
<tone, words of the role, what I get wrong>
```

`tools` leaves out file and shell access so the persona cannot read the research. `omitClaudeMd` keeps the project's instructions out.

## Test before shipping

Ask one neutral question, one leading question and one question outside its sources. It passes when the second is flagged (`PERSONA-07`) and the third gets "I don't know" (`PERSONA-05`).
