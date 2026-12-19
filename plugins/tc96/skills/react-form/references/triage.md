---
description: The cut between a native form and a form library.
---

# Triage: native form or a form library

A router, not a copy. The cut is declared in [React - Form Authoring](../../../docs/react/react-form-authoring.md) § 2 and in the RHF triage in [React Hook Form](../../../docs/react/react-hook-form.md) § 5.4. This file does not contradict either.

```
Does the form need ANY of these?
 · cross-field validation (one field decides what another accepts)
 · conditional fields
 · a dynamic list of fields (add or remove rows)
├── NO  → native form: <form action>, FormData, useActionState
│         (React - Forms and Actions; REACT-FORM-01, -02, -04, -05)
└── YES → a form library: React Hook Form (`react-hook-form`) or TanStack Form (`tanstack-form`)
```

The RHF triage (hub § 5.4) names five triggers: per-field validation while typing, per-field errors, a dynamic array, several steps, dependency between fields. Its list stands. Read it before overriding the answer above. Where the two seem to differ, the existing RHF triage wins for deciding whether a library is justified; this skill only adds the three-question shortcut.

Which library: the one the project already depends on (`package.json`: `react-hook-form` or `@tanstack/react-form`). Both, or neither: ask the person. Then `references/tasks.md` orders the work and the library's own skill holds its rules.

| Signal | Answer |
| --- | --- |
| a login with two fields and one server error | native |
| a form whose "end date" depends on "start date" | library |
| a field that appears when a toggle is on | library |
| rows the user adds and removes | library |
| a wizard | library |

Record the decision in one sentence naming the trigger. If no trigger can be named, it is native.

Remote data the form edits is `tanstack-query`'s, never a static `defaultValues`: `../../react-hook-form/references/rules/remote-values-option.md` for RHF, `../../tanstack-form/references/rules/core-remote-initial-values.md` for TanStack Form.
