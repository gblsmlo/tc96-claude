# Writing skills

How a skill of the tc96-claude package is structured and written. Follow
the five parts, in order, whenever a skill is created or changed.

## Structure

- A `SKILL.md` holds the workflow of its skill, never a rule another skill
  also needs. Under 300 lines.
- A rule, a decision matrix or an architecture that more than one skill
  uses is a reference: one file per subject, in the `references/` folder of
  the skill that owns the subject. The other skills point to it by relative
  path (`../<skill>/references/<file>.md`).
- Each rule is written in one file only. Everywhere else it is a pointer,
  never a second statement. A divergence table and a "what to avoid" table
  mirror the rules and name the file that decides.
- A skill reads the rules in force from the target project first: for each
  prefix in its `rules:` frontmatter, the project's `docs/foundations/` or
  `docs/stack/`. It uses the plugin's note only when the project has none.
  When the project's doc has another major version, or lists the rule in
  `local-changes`, the skill follows the project and reports the
  difference. A project file is named in backticks, never linked (it does
  not exist in the package), so § Links is unchanged. What the project
  decides outside its docs is read from its code and configuration, or
  asked.
- A reference stays under 200 lines, so it is read whole. No glossary
  file: a term is defined where it is first used.
- A deterministic or repeated step is a script in `scripts/`. The skill
  describes only the options, results and exit codes the script has.

## SKILL.md sections, in this order

1. Frontmatter: `name`, a `description` of at most 240 characters that
   says what the skill does and when another skill takes over, `tags`, and
   `rules:` when the skill cites rule IDs: the prefixes of those IDs, each
   `PREFIX@^N` when the note defining it has a `version:` (N is its major),
   else the bare prefix. `defines:` appears only in a skill's
   `references/rules.md` catalog (`KNOW-01`), never in `SKILL.md`.
2. One paragraph: what the skill delivers.
3. `## References`: a table `File | Holds | Read at` (the step that needs
   it).
4. `## When this skill stops or hands over`: a table `Case | Do`, with the
   question-only request, the requests of sibling skills, and what is
   missing in the project.
5. The steps, numbered. A step that checks something is a table
   `Check | How | Passes when`.
6. The report: a pointer to the one shared report shape.
7. `## Links`, only when the text outside `## References` names a file
   outside `plugins/tc96/docs/` (see § Links).

## Links

- In the text, a link points only to a note in `plugins/tc96/docs/`:
  `[Schema First](../../docs/schema-first/README.md)`.
- Any other target (a skill's reference, a rule file, a script, another
  skill, `referencias/`, a template, an external URL) is named in the
  text without a link: a path in backticks (`` `references/shape.md` ``),
  a title as plain text. The link goes, once per target, into the list at
  the end of the file.
- The list at the end is `## Links` in a `SKILL.md`, whose `## References`
  table keeps its links and its place (§ SKILL.md sections, item 3). In
  any other file it is `## References`; when the file already ends with a
  `## References` or `## Sources` section, the entries are added there.
- A section that already lists sources (`## References`, `## Sources`,
  `## Related`) and a code block keep their links as they are.

## Writing

- Write for an agent that has to decide: every step can be executed from
  what is written, with no guess.
- A decision is a table: the question or the case in the first column,
  what to do in the last. Questions asked in order say "the first yes
  wins".
- Imperative, short sentences. One example per rule, in backticks, in the
  same row or bullet.
- A pointer names the file and the section or number (`plays.md § Weak
  plays`, `project.md § 4`, `row 12`, `note 5`) and the target says what
  the pointer promises. No chain of pointers: at most one hop to the rule.
- A placeholder (`<tmp>`, `<scripts>`) is defined once, in the reference
  every skill reads first, or spells out its content in words.
- Say why only where the reason changes what the agent does.
- What a skill never does without the person's yes (edit configuration,
  install an addon, change the component) is written once, with the text
  to give in the report.

## Before calling a skill done

- `scripts/check_skill.py` checks that every pointer resolves to an
  existing section, and that no link outside `## References` and
  `## Links` leaves `plugins/tc96/docs/` (§ Links).
- A fresh agent with no context walks a fixed list of situations
  (existing project, project from zero, question only, each missing tool)
  and reports only, with `file:line`: a step that cannot be executed, a
  pointer that does not say what it promises, a rule stated in two files,
  a contradiction, an undefined term, a mention of a file outside the
  package (except the project files § Structure names in
  backticks), a mismatch between the text and a script. Preferences go in a
  separate list.
- Every finding is fixed, and the count is reported with what was not
  re-read or not run in a real project.

