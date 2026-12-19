---
name: react-form
description: Builds or reviews a React form: native form vs a library, who owns submission state, server-error flow, reset. Not for field mechanics (react-hook-form, tanstack-form), the schema (zod-write) or a verdict on a diff (react-review).
docs:
  - /reactjs/react.dev
  - ../../docs/react/react-form-authoring.md
  - ../../docs/react/react-forms-and-actions.md
  - ../../docs/react/react-js.md
tags:
  - skill
  - react
  - forms
rules:
  - REACT-ASYNC
  - REACT-BP
  - REACT-EFFECT
  - REACT-FORM
  - REACT-FRM
  - REACT-PAT
  - REACT-PERF
  - REACT-PURE
  - REACT-RSC
  - REACT-STATE
  - RHF-BRIDGE
  - TSQ-MUT
hooks:
  PostToolUse:
    - matcher: "Edit|Write|MultiEdit"
      hooks:
        - type: command
          command: 'bash -c ''for d in "$CLAUDE_PROJECT_DIR/.claude/hooks" "${CLAUDE_PLUGIN_ROOT:-/nonexistent}/hooks"; do [ -x "$d/biome-format.sh" ] && exec "$d/biome-format.sh"; done; exit 0'''
---

# react-form

Decide what surrounds a form: native form or a form library, who owns the "saving" state, where the data is read, how a submit settles and what a reset resets. The skill holds no rule text: [React - Form Authoring](../../docs/react/react-form-authoring.md) wins, and a rule that already has an ID elsewhere is cited, never restated. Library mechanics live in the library's skill, which this skill routes to; the Zod rules live in `zod`.

## References

| File | Holds | Read at |
| --- | --- | --- |
| [React - Form Authoring](../../docs/react/react-form-authoring.md) §§ 1-2 | how to use the note; the triage | always |
| [triage.md](references/triage.md) | the cut between a native form and a library | step 1 |
| [id-map.md](references/id-map.md) | ID to note and section, generated | step 5, before citing |
| [React - Form Authoring](../../docs/react/react-form-authoring.md) § 3 | the owner of "saving" | step 2 |
| [React - Form Authoring](../../docs/react/react-form-authoring.md) § 4 | the submit handler | step 3 |
| [React - Form Authoring](../../docs/react/react-form-authoring.md) § 5 | errors; then the library skill's rule only if a library was chosen | step 3 |
| [React - Form Authoring](../../docs/react/react-form-authoring.md) §§ 6-7 | settle, reset | step 4 |
| [tasks.md](references/tasks.md) | the five library tasks, the order of decisions and the rule file to read for each | step 1, on a library; then ONE of `react-hook-form` or `tanstack-form`, never both |
| [diagnosis.md](references/diagnosis.md) | symptom, likely cause, satellite (React Hook Form; TanStack Form: its skill's Symptoms) | a form that misbehaves |
| [submission-owner.md](references/submission-owner.md) | `isSubmitting` (React Hook Form or TanStack Form) against `isPending`: pick one and declare which | step 2, who disables the button |
| [precedence.md](references/precedence.md) | which skill wins a clash | on a clash |
| [example-invoice-entry.md](references/example-invoice-entry.md) | worked case, from the triage to the submit | step 1 |
| `scripts/probes.sh`, `scripts/rhf-probes.sh` | the probes of step 5; twelve RHF probes, run by `probes.sh` when `useForm(` is in the target | step 5 |
| `scripts/generate-id-map.sh`, `scripts/check-consistency.sh` | regenerate the map and check IDs after editing the note | after editing the note |
| project `docs/foundations/` and `docs/stack/` | the rules in force for the prefixes in `rules:`; the plugin note is the fallback | before the first step |

The rules of each library are in its skill: `../react-hook-form/SKILL.md` and `../tanstack-form/SKILL.md` (step 3 of each lists them). Point to them, never restate them.

## When this skill stops or hands over

| Case | Do |
| --- | --- |
| React Hook Form mechanics (`register`, `Controller`, `formState`, arrays, wizard) | `react-hook-form`; [tasks.md](references/tasks.md) and [diagnosis.md](references/diagnosis.md) route to it. |
| TanStack Form mechanics (`useForm`, `form.Field`, `form.Subscribe`, validators) | `tanstack-form`. |
| The schema itself (rules, messages, transforms) | `zod-write`. |
| The native Action APIs themselves | [React - Forms and Actions](../../docs/react/react-forms-and-actions.md). |
| Remote data the form edits, mutations, `isPending` | `tanstack-query`. |
| A schema shared with the API | `elysia-schema`; a table's generated schemas have no skill (`DRZ-ZOD-*`). The schema's own rules: `zod-write`. |
| Writing a custom Hook | `react-hook`. |
| Render cost, provider and shared state | `react-best-practices`. |
| A verdict on a diff | `react-review`. |
| A stack skill disagrees with this one | [precedence.md](references/precedence.md) decides. The library skills own the mechanics; this skill decides the cut before them. |
| The project's doc for a prefix in `rules:` has another major version, or lists the rule in `local-changes` | Follow the project and report the difference. |

## Steps

| Task | Run |
| --- | --- |
| new form | steps 1 to 4 |
| new form with a library, controlled component, Zod, field array, wizard | step 1, then [tasks.md](references/tasks.md) § 1 to § 5 |
| React Hook Form re-render per keystroke, a field that does not submit | [diagnosis.md](references/diagnosis.md); TanStack Form: `../tanstack-form/SKILL.md` Symptoms |
| who disables the button | [submission-owner.md](references/submission-owner.md) |
| a part of the form ignores "saving" | step 2 |
| submit handler reads the DOM; server error or validation | step 3 |
| close, reset, keep values | step 4 |
| check an existing form | step 5 |

### 1. Triage

Run the cut in [triage.md](references/triage.md): no cross-field validation, no conditional fields, no dynamic list means a native form; otherwise a library, the one the project already uses. Say which trigger decided it in one sentence. On a library, continue in [tasks.md](references/tasks.md), then in the library's skill.

### 2. Who owns submission

Find the one owner of "saving" and check that every part of the form reads it, including parts in a footer or toolbar (`REACT-FRM-01`, `REACT-BP-34`). Which state disables the button: [submission-owner.md](references/submission-owner.md). One submit path, never `<form action>` with `onSubmit` (`RHF-BRIDGE-01`).

### 3. Validation and errors

Read the data before the first `await` (`REACT-FRM-02`). An expected error is state (`REACT-ASYNC-09`); a field error from the server goes in through the library: `../react-hook-form/references/rules/err-server-error-setError.md`, `../tanstack-form/references/rules/submit-server-errors.md`. The schema is not built here (`zod-write`, `elysia-schema`).

### 4. Settle and reset

Success closes or resets, failure keeps the values (`REACT-FRM-03`). Disable every control that changes the outcome. A controlled field resets its own state (`REACT-FRM-04`); a library reset follows `../react-hook-form/references/rules/state-reset-after-submit.md` or `../tanstack-form/references/rules/submit-reset.md`.

### 5. Self-check

```bash
bash "${CLAUDE_SKILL_DIR}/scripts/probes.sh" <target>
```

Pass the narrowest target the diff allows. When `useForm(` appears in the target, the script also runs `rhf-probes.sh` (probes 3 and 9 have a high false-positive rate). A probe points; it is not a finding: a finding needs the passage read and a `file:line`. Probes only cover the shapes `rg` can see.

Report:

```
`RULE-ID` — file:line
<what is wrong, one sentence>
Fix: <concrete change>
See React - Form Authoring § <section>.
```

An ID exists elsewhere: cite the canonical one. Never cite an alias from [React.js](../../docs/react/react-js.md) § 6.2. No ID: "Suggestions (no rule)". Never invent a `REACT-FRM-*`. Declare what was not verified. After editing the note, run `scripts/generate-id-map.sh`, then `scripts/check-consistency.sh`.
