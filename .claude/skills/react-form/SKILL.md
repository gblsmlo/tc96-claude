---
name: react-form
description: 'Builds or reviews a form in React by first choosing between a native form (`action`, `FormData`, `useActionState`) and React Hook Form, then deciding who owns submission state, where the data is read, how server errors reach the user and how a submit settles and resets, citing `REACT-FRM-*` for new rules and the existing `REACT-FORM-*` and `RHF-*` IDs for the rest. Use for "native form or React Hook Form", "the footer toggle stays enabled while saving", "currentTarget is null", "where does the server error go", "form.reset does not clear the input", "close or reset after submit". Not for remote data (tanstack-query), a schema shared with the API (drizzle-zod, elysia-schema), the React Hook Form docs themselves (`docs/react/react-hook-form*.md`), writing generic Hooks (react-hook), performance (react-best-practices) or a verdict on a diff (react-review).'
source: "[React - Form Authoring](../../docs/react/react-form-authoring.md)"
docs:
  - /reactjs/react.dev
tags:
  - skill
  - react
  - forms
hooks:
  PostToolUse:
    - matcher: "Edit|Write|MultiEdit"
      hooks:
        - type: command
          command: 'bash -c ''for d in "$CLAUDE_PROJECT_DIR/.claude/hooks" "$HOME/.claude/hooks" "${CLAUDE_PLUGIN_ROOT:-/nonexistent}/hooks"; do [ -x "$d/biome-format.sh" ] && exec "$d/biome-format.sh"; done; exit 0'''
---

# react-form

> **Source:** [React - Form Authoring](../../docs/react/react-form-authoring.md). This skill holds no rule text; what the note says wins. Rules that already have an ID live in their own note and are cited, never restated.
> **API surface:** Context7 `/reactjs/react.dev`. The rule and its ID come from the family's docs.

## Scope

| The question is… | Go to |
| --- | --- |
| native form or React Hook Form, who owns "saving", where to read the data, settle, reset | **this skill** |
| React Hook Form mechanics (`register`, `Controller`, `formState`, arrays, wizard) | **this skill**, [tasks.md](references/tasks.md) and [diagnosis.md](references/diagnosis.md) |
| the native Action APIs themselves | [React - Forms and Actions](../../docs/react/react-forms-and-actions.md) |
| remote data the form edits | `tanstack-query` |
| a schema shared with the API | `drizzle-zod` · `elysia-schema` |
| writing a custom Hook | `react-hook` |
| render cost | `react-best-practices` |
| a verdict on a diff | `react-review` |

## Load

```
ALWAYS                  note § 1, § 2 · references/triage.md · references/id-map.md
OWNER OF "SAVING"       note § 3
SUBMIT HANDLER          note § 4
ERRORS                  note § 5, then the RHF-ERR-* satellite only if the answer is RHF
SETTLE, RESET           note § 6, § 7
RHF TASK                references/tasks.md, ONE React Hook Form satellite at a time (never all three)
RHF SYMPTOM             references/diagnosis.md
WHO DISABLES THE BUTTON references/submission-owner.md
A RULE CLASHES          references/precedence.md
NEVER                   restate a rule that has an ID elsewhere
```

References: `triage.md`, `precedence.md`, `id-map.md` (ID to note and section, generated), and for React Hook Form work:

| File | What for |
| --- | --- |
| `references/tasks.md` | the five RHF tasks, with the order of decisions and what to check in each |
| `references/submission-owner.md` | `isSubmitting` x `isPending`: pick one and declare which |
| `references/diagnosis.md` | symptom, likely cause, satellite |
| `references/example-invoice-entry.md` | worked case, from the triage to the submit |
| `scripts/rhf-probes.sh` | twelve RHF probes; `probes.sh` runs them when `useForm(` is in the target |

The `RHF-*` rules live in the library's docs: [React Hook Form](../../docs/react/react-hook-form.md) and its three satellites (Registration and Control, Validation and Resolvers, State and Performance).

## Routing by task

| Task | Steps |
| --- | --- |
| new form | 1 → 2 → 3 → 4 |
| new RHF form, controlled component, Zod, field array, wizard | 1, then `references/tasks.md` § 1 to § 5 |
| RHF re-render per keystroke, a field that does not submit | `references/diagnosis.md` |
| who disables the button (`isSubmitting` or `isPending`) | `references/submission-owner.md` |
| a part of the form ignores "saving" | 2 |
| submit handler reads the DOM | 3 |
| server error or validation | 3 |
| close, reset, keep values | 4 |
| check an existing form | 5 |

## Step 1 — Triage

Run the cut in `${CLAUDE_SKILL_DIR}/references/triage.md`: no cross-field validation, no conditional fields, no dynamic list means a native form; otherwise React Hook Form. Say which trigger decided it in one sentence. On RHF, continue in `${CLAUDE_SKILL_DIR}/references/tasks.md` for the mechanics.

## Step 2 — Who owns submission

Find the one owner of "saving" and check that every part of the form reads it, including parts in a footer or toolbar (`REACT-FRM-01`, `REACT-BP-34`). RHF forms: `RHF-BRIDGE-01`, `RHF-BRIDGE-05`.

## Step 3 — Validation and errors

Read the data before the first `await` (`REACT-FRM-02`). An expected error is state (`REACT-ASYNC-09`); with RHF, `RHF-ERR-02`..`RHF-ERR-04`. The schema is not built here (`drizzle-zod`, `elysia-schema`).

## Step 4 — Settle and reset

Success closes or resets, failure keeps the values (`REACT-FRM-03`). Disable every control that changes the outcome. A controlled field resets its own state (`REACT-FRM-04`); an RHF reset follows `RHF-STATE-02`.

## Step 5 — Self-check

```bash
bash "${CLAUDE_SKILL_DIR}/scripts/probes.sh" <target>
```

Pass the narrowest target the diff allows. When `useForm(` appears in the target, the script also runs `rhf-probes.sh` (twelve RHF probes; probes 3 and 9 have a high false-positive rate). A probe points; it is **not a finding**. A finding needs the passage read and a `file:line`. Probes only cover the shapes `rg` can see.

Report:

```
`RULE-ID` — file:line
<what is wrong, one sentence>
Fix: <concrete change>
See React - Form Authoring § <section>.
```

An ID exists elsewhere: cite the canonical one. Never cite an alias from [React.js](../../docs/react/react-js.md) § 6.2. No ID: "Suggestions (no rule)". **Never invent a `REACT-FRM-*`.** Declare what was not verified.

After editing the note, run:

```bash
bash "${CLAUDE_SKILL_DIR}/scripts/generate-id-map.sh"
bash "${CLAUDE_SKILL_DIR}/scripts/check-consistency.sh"
```

## Neighbors

| Layer | Skill |
| --- | --- |
| React Hook Form mechanics | this skill: `references/tasks.md`, `references/diagnosis.md` |
| remote data, mutations, `isPending` | `tanstack-query` |
| shared schema | `drizzle-zod` · `elysia-schema` |
| provider and shared state | `react-best-practices` |
| generic Hooks | `react-hook` |
| a verdict on a diff | `react-review` |

## Precedence

When this skill and a stack skill disagree, `${CLAUDE_SKILL_DIR}/references/precedence.md` decides. The `RHF-*` notes own RHF mechanics; this skill decides the cut before them, routes to the note and cites the rules in it.
