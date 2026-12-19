---
description: Which skill wins when a form rule meets a stack skill.
---

# Precedence: this skill against the stack

A router, not a copy: the decisions live in [React - Form Authoring](../../../docs/react/react-form-authoring.md) § 8. When this skill and a stack skill disagree, this table says who wins.

| Topic | Here | The stack skill | Winner |
| --- | --- | --- | --- |
| remote data a form edits or submits | `REACT-FRM-01`: provider owns "saving" | `tanstack-query` owns the mutation and its `isPending` | `tanstack-query` owns the data and the mutation. The provider exposes `isPending` and never copies remote data (`REACT-PAT-03`; `../../react-hook-form/references/rules/remote-values-option.md`, `../../tanstack-form/references/rules/core-remote-initial-values.md`). |
| shape of the validation schema | `REACT-ASYNC-09`: error is state | `drizzle-zod` · `elysia-schema` define the schema | The schema skills. The form consumes it; it never declares a parallel one (`../../react-hook-form/references/rules/val-derive-form-type.md`, `../../tanstack-form/references/rules/val-one-schema.md`). |
| a form library's mechanics | triage and the cut only | `react-hook-form` · `tanstack-form` | the library's skill for fields, validation, state, arrays, steps. Where a statement here differs from a rule there, the library's rule wins. |
| who owns the submission | `REACT-FRM-01`: one owner, every part reads it | `submission-owner.md` | `submission-owner.md` chooses the owner for RHF and TanStack Form; `REACT-FRM-01` only requires that all parts read it. |
| reset after success | `REACT-FRM-04`: controlled fields reset themselves | `../../react-hook-form/references/rules/state-reset-after-submit.md` · `../../tanstack-form/references/rules/submit-reset.md` | the library's rule for its own `reset`; `REACT-FRM-04` for native `reset()` and state held outside the library. |
