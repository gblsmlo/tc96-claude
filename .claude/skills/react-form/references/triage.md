# Triage: native form or React Hook Form

> A router, not a copy. The cut is declared in [React - Form Authoring](../../../docs/react/react-form-authoring.md) § 2 and in the RHF triage in [React Hook Form](../../../docs/react/react-hook-form.md) § 5.4. This file does not contradict either.

```
Does the form need ANY of these?
 · cross-field validation (one field decides what another accepts)
 · conditional fields
 · a dynamic list of fields (add or remove rows)
├── NO  → native form: <form action>, FormData, useActionState
│         (React - Forms and Actions; REACT-FORM-01, -02, -04, -05)
└── YES → React Hook Form (references/tasks.md; RHF-* notes)
```

The RHF triage (hub § 5.4) names five triggers: per-field validation while typing, per-field errors, a dynamic array, several steps, dependency between fields. Its list stands. Read it before overriding the answer above. Where the two seem to differ, the existing RHF triage wins for deciding whether RHF is justified; this skill only adds the three-question shortcut.

| Signal | Answer |
| --- | --- |
| a login with two fields and one server error | native |
| a form whose "end date" depends on "start date" | RHF |
| a field that appears when a toggle is on | RHF |
| rows the user adds and removes | RHF |
| a wizard | RHF |

Record the decision in one sentence naming the trigger. If no trigger can be named, it is native.

Remote data the form edits is `tanstack-query`'s, never a static `defaultValues` (`RHF-BRIDGE-03`).
