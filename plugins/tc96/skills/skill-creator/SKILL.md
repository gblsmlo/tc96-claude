---
name: skill-creator
description: Creates or changes a skill of the tc96 package by its writing rules (structure, SKILL.md sections, links, writing) and closes with the done check. Evals and trigger tuning: anthropic-skills:skill-creator.
tags:
  - skill
  - authoring
  - tc96
---

# skill-creator

Write a new skill of the tc96 package, or change one, and prove it follows
the package's writing rules: the script passes, a fresh agent walks it with
no finding left in the lines written or changed, and what was not checked
is named in the report.

## References

Read the section a step names, whole, when the step is reached.

| File | Holds | Read at |
| --- | --- | --- |
| [rules.md](references/rules.md) | the writing rules, one section each: Structure, SKILL.md sections, Links, Writing, Before calling a skill done | step 1 (whole) |
| `scripts/check_skill.py` | the mechanical part of the done check; what it covers, its output and exit codes are in its docstring | step 5 |

## When this skill stops or hands over

| Case | Do |
| --- | --- |
| A question only (`where does a shared rule go?`) | Answer from rules.md and name the section (`rules.md § Structure`). Write nothing. |
| The working folder is not the tc96-claude repository root (no `plugins/tc96/skills/`) | Stop: "The tc96-claude repository is not checked out here; open it and ask again." |
| A skill outside `plugins/tc96/skills/` | `anthropic-skills:skill-creator`. |
| Evals, a benchmark, or tuning when the description triggers | `anthropic-skills:skill-creator`, after step 5 passes. |
| A change to a note in `plugins/tc96/docs/` with no skill change | Edit the note; this skill writes skills only. |
| What the skill should deliver is not clear from the request | Ask: "What should `<name>` deliver, and which skill takes over after it?" Write nothing until it is answered. |
| `python3` missing | Step 5, row Script: read the files against each check the script's docstring lists; it passes when no file breaks one. Write `not run: check_skill.py (python3 missing)` in the report. |
| No Agent tool | Step 5, rows Fresh agent and Fixes: walk the situations yourself, rerun only the script after the fixes, and write `not run: fresh agent (no Agent tool)` in the report. |

## Steps

Run every command from the tc96-claude repository root.

1. **Read the rules and set the mode.** Read rules.md whole. Then, the
   first yes wins:

   | Question | Do |
   | --- | --- |
   | Does the request name a skill that has `plugins/tc96/skills/<name>/SKILL.md`? | Change: read the whole skill folder. |
   | Does the request name a skill to change that does not exist? | Stop and ask: "`<name>` does not exist; create it as a new skill?" |
   | Does another skill take the same input and give the same output? (read `grep -h "^description:" plugins/tc96/skills/*/SKILL.md`) | Stop and ask: "Change `<that skill>` instead of creating a new one?" |
   | Otherwise | New: name it in kebab-case with the prefix its subject's skills share (`schema-write`, `schema-review` → `schema-<verb>`); with no such prefix, a name of its own (`chrome-devtools`). |

   Write down the hand-over skills: each skill whose description takes
   over before or after this one.
2. **Place each rule once.** For every rule the skill will state, search
   the package (`grep -rn "<key words>" plugins/tc96/`) and place it by
   rules.md § Structure. When two files already state the rule
   differently, stop and ask which one decides, quoting both lines with
   `file:line`.
3. **Write the files.** Follow rules.md § Structure, then § SKILL.md
   sections, § Links and § Writing. The hand-over skills of step 1 fill
   `## When this skill stops or hands over`.
4. **Register a new skill.** A changed skill skips this step.

   | File | Do |
   | --- | --- |
   | `README.md` at the repository root, the family table under the heading `### Skills` (not `### Skills: plugin tc96`) | Add the skill to the row of its subject, or a new row: first cell: the subject in the table's language (`Schemas`, `Navegador`); second cell: `` `<name>` (<what it delivers>) ``. |
   | `plugins/tc96/.claude-plugin/plugin.json` | Never edit `version` without the person's yes; write "version not bumped" in the report. |

5. **Run the done check.** It applies rules.md § Before calling a skill
   done. For a changed skill, fix the findings on lines you wrote or
   changed; list the others under `Open` in the report.

   | Check | How | Passes when |
   | --- | --- | --- |
   | Script | `python3 ${CLAUDE_SKILL_DIR}/scripts/check_skill.py plugins/tc96/skills/<name>` | exit 0 |
   | Fresh agent | An Agent call with no context of this conversation, given the skill folder, the path of rules.md, the situations below, and the order to report as rules.md § Before calling a skill done says | no finding left on lines written or changed |
   | Fixes | Fix every finding of both rows, run the script again, and give the fresh agent the fixed files once more | exit 0, and the second walk finds nothing new |

   The situations: the situations rules.md § Before calling a skill done
   names, read for the skill's own domain, plus every row of its
   `## When this skill stops or hands over`. A skill with no project of
   its own (like this one) uses: create, change, question only, and each
   tool it needs missing.

   `${CLAUDE_SKILL_DIR}` is this skill's folder, set by Claude Code.

## Report

End with this block, in this order; leave a line out only when it has
nothing to say.

```text
Skill: <name> — <new|changed>
Files: <each file written or changed>
Rules placed: <rule> → <file § section> (pointer | new)
Registered (new only): README.md family table; version not bumped
Checks: check_skill.py → <exit>; fresh agent → <n> findings, <n> fixed; preferences: <n>
Not run: <check> (<why>); not re-read: <files>
Open: <each question the request does not settle; findings left in lines not changed>
```
