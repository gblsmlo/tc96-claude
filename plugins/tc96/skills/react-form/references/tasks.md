---
description: The five form tasks, each routed to the skill and rule that carries it.
---

# The five tasks

## Contents

- [1. Building a new form](#1-building-a-new-form)
- [2. Integrating a controlled UI component](#2-integrating-a-controlled-ui-component)
- [3. Validating with Zod and mapping errors onto fields](#3-validating-with-zod-and-mapping-errors-onto-fields)
- [4. Conditional fields and dynamic lists](#4-conditional-fields-and-dynamic-lists)
- [5. Submitting](#5-submitting)
- [Related](#related)

A task to skill router. It states no rule, signature or option: the rules of React Hook Form are the
`react-hook-form` skill's (`../../react-hook-form/SKILL.md` step 3 lists the rule for each code shape, aliases included),
the Zod side is the `zod` skill's. A TanStack Form has the same shape in `../../tanstack-form/SKILL.md` step 3.
This file only orders the tasks and keeps what `react-form` decides.

---

## 1. Building a new form

The order of **decisions** — not the order of writing the JSX:

1. **Schema first**, written as the `zod` skill says; the form's type derives from it (`../../react-hook-form/references/rules/val-derive-form-type.md`).
2. **`defaultValues` covering every field**, the conditional ones included (`../../react-hook-form/references/rules/core-default-values.md`).
3. **`mode` / `reValidateMode`**, a declared choice (`../../react-hook-form/references/rules/val-mode.md`).
4. **Field by field**: `register` or `Controller` (`../../react-hook-form/references/rules/core-register-or-controller.md`); then task 2.
5. **Only then the submit's owner**: task 5.

Every other rule the code needs is in `../../react-hook-form/SKILL.md` step 3. Read the rows that match, never this file.

---

## 2. Integrating a controlled UI component

The criterion is technical, not about the library: check **the component** (does it forward `ref` and emit a native `onChange`?), not the package. The rule is `../../react-hook-form/references/rules/core-register-or-controller.md`; `field` is spread first (`../../react-hook-form/references/rules/ctrl-spread-field-first.md`) and `field.onChange` never gets `undefined` (`../../react-hook-form/references/rules/core-onchange-never-undefined.md`). A nested field reads state as `../../react-hook-form/references/rules/state-useformstate-nested.md` says. A reusable field component: the rows "builds a reusable field component" and "uses `useFormContext`" of `../../react-hook-form/SKILL.md` step 3.

---

## 3. Validating with Zod and mapping errors onto fields

The schema is the single source, from client to server, written as the `zod` skill says. In the form:

- A rule **between** fields lives in the schema (`../../react-hook-form/references/rules/val-cross-field-refine.md`); with a resolver no `register` rule runs (`../../react-hook-form/references/rules/val-no-rules-with-resolver.md`), and `deps` is the only exception it names.
- A server field error comes in through `setError`, a global one under `root` (`../../react-hook-form/references/rules/err-server-error-setError.md`); how long it survives is `../../react-hook-form/references/validation.md § Error lifetimes`.
- An **expected** error is state, never an exception thrown from the `onSubmit` (`REACT-ASYNC-09`); an **unexpected** one rises to the feature's Error Boundary (`REACT-PAT-06`).
- Client validation is UX, not a guarantee: the server revalidates and authorizes (`REACT-RSC-06`).

---

## 4. Conditional fields and dynamic lists

**Conditional.** Reading the value that decides the condition, and what unmounting does to a hidden field: `../../react-hook-form/references/rules/perf-no-root-watch.md` and `../../react-hook-form/references/rules/state-unregister-hidden-field.md`.

**List.** `../../react-hook-form/references/rules/array-key-field-id.md`; the other list rules are the "has a list of rows" row of `../../react-hook-form/SKILL.md` step 3. A long list costs node volume: `../../react-hook-form/references/reading-state.md § When the form renders too often`.

**Wizard.** The step belongs to the URL (`REACT-PAT-10`, `tanstack-router`). The form holds values; the route holds **where the user is**. The step rules are the "spans several steps" row of `../../react-hook-form/SKILL.md` step 3.

---

## 5. Submitting

A single owner: `<form action={...} onSubmit={handleSubmit(...)}>` is the bug where the order of execution stops being yours (`RHF-BRIDGE-01`). Which state disables the button: `submission-owner.md`.

**a) A TanStack Query mutation** (there is a cache to invalidate):

- `handleSubmit` validates and calls `mutateAsync` **inside it**; `mutateAsync` throws, so a `try/catch` is required (`TSQ-MUT-04`) and the expected failure comes back through `setError`.
- The mutation owns the send, the cache and the **optimism** (`RHF-BRIDGE-04`; not an alias of `REACT-FORM-07`, which is about `useOptimistic` not being the source of truth). Optimism in the form, never.
- What the write made stale is the mutation's decision: `tanstack-query`.
- Filling in with remote data is not a static `defaultValues`: `../../react-hook-form/references/rules/remote-values-option.md`.

**b) A Server Function / Server Action:**

- The dispatch leaves from inside the `handleSubmit`; no `<form action>`, no bridge through a `useEffect` (`RHF-BRIDGE-02`).
- `useActionState`'s `state` and `isPending` are read directly in the JSX; copying them into the form creates a second state that diverges.
- Only the **field** error comes back to the form, through `setError` (`../../react-hook-form/references/rules/err-server-error-setError.md`).
- The server function is a public endpoint: it authenticates, validates and authorizes (`REACT-RSC-06`).

**After the submit:** `../../react-hook-form/references/rules/state-reset-after-submit.md` for RHF; `../../tanstack-form/references/rules/submit-reset.md` for TanStack Form. Whether the submit closes or resets at all is `REACT-FRM-03`.

---

## Related

- `../../react-hook-form/SKILL.md` step 3 and `../../tanstack-form/SKILL.md` step 3: the rule for each code shape
- `submission-owner.md`: who disables the button
- `diagnosis.md`: symptom to cause to rule
