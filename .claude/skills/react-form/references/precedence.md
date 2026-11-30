# Precedence: this skill against the stack

> A router, not a copy: the decisions live in [React - Form Authoring](../../../docs/react/react-form-authoring.md) § 8. When this skill and a stack skill disagree, this table says who wins.

| Topic | Here | The stack skill | Winner |
| --- | --- | --- | --- |
| remote data a form edits or submits | `REACT-FRM-01`: provider owns "saving" | `tanstack-query` owns the mutation and its `isPending` | `tanstack-query` owns the data and the mutation. The provider exposes `isPending` and never copies remote data (`REACT-PAT-03`, `RHF-BRIDGE-03`). |
| shape of the validation schema | `REACT-ASYNC-09`: error is state | `drizzle-zod` · `elysia-schema` define the schema | The schema skills. The form consumes it; it never declares a parallel one (`RHF-VAL-04`). |
| RHF mechanics | triage and note rules only | the `RHF-*` notes | the `RHF-*` notes for `register`, `Controller`, `formState`, arrays, steps. |
| who owns the submission | `REACT-FRM-01`: one owner, every part reads it | `RHF-BRIDGE-01`, `RHF-BRIDGE-05` | The `RHF-BRIDGE-*` IDs choose the owner in RHF; `REACT-FRM-01` only requires that all parts read it. |
| reset after success | `REACT-FRM-04`: controlled fields reset themselves | `RHF-STATE-02` | `RHF-STATE-02` for RHF's `reset`; `REACT-FRM-04` for native `reset()` and state held outside RHF. |
