---
title: React Hook Form
description: What React Hook Form decides together with the rest of the stack: submission owner, how a skill consumes it and the RHF-BRIDGE rules.
defines: RHF-BRIDGE
tags:
  - react
  - forms
  - react-hook-form
  - frontend
  - reference
  - agent-context
verified-at: 2026-08-15
docs:
  - https://react-hook-form.com/get-started
---

# Guided reference

Severity is fixed by this note: the Severity column of each table is the severity of the rule, and a review never reclassifies it.

## Contents

- [1. How to use this doc](#1-how-to-use-this-doc)
- [5.4 Who owns the submission?](#54-who-owns-the-submission)
- [6. Normative rules](#6-normative-rules)
- [7. Skill contract](#7-skill-contract)
- [8. Bridges to the stack](#8-bridges-to-the-stack)

**What this note is.** What React Hook Form decides together with the rest of the stack: who owns the submission (§ 5.4), how a skill consumes RHF (§ 7) and the bridges to the stack with the `RHF-BRIDGE-01`, `-02`, `-04` and `-05` rules (§ 8). The library itself (mental model, API, decision trees and every other `RHF-*` rule) lives in the `react-hook-form` skill: [SKILL.md](../../skills/react-hook-form/SKILL.md).

**What it is not.** It does not replace the source. When they diverge, the official React Hook Form documentation (front matter `docs:`) wins, and this note must be corrected.

This doc assumes [React.js](react-js.md). RHF does not replace any React rule — it adds a layer. `REACT-PURE-*` and `REACT-HOOK-*` still apply inside every form component.

---

## 1. How to use this doc

Load the `react-hook-form` skill: [SKILL.md](../../skills/react-hook-form/SKILL.md) § References says which reference each task reads. Open this note for § 5.4 before deciding to use RHF, and for § 8 when the form submits through a Server Action or a TanStack Query mutation.

| Former section | Now in |
| --- | --- |
| 2. Mental model | [reading-state.md](../../skills/react-hook-form/references/reading-state.md) § The subscription is created by the read · [validation.md](../../skills/react-hook-form/references/validation.md) § Three layers, one at a time |
| 3. Package boundaries · 4. API map | [api-useform.md](../../skills/react-hook-form/references/api-useform.md) § Packages, § Options, § Methods · [api-fields.md](../../skills/react-hook-form/references/api-fields.md) |
| 5.1 How do I connect this field? | [api-fields.md](../../skills/react-hook-form/references/api-fields.md) § register, § Controller and useController |
| 5.2 I need to read a value | [reading-state.md](../../skills/react-hook-form/references/reading-state.md) § Which read to use |
| 5.3 Where do I validate? | [validation.md](../../skills/react-hook-form/references/validation.md) § Three layers, one at a time, § Async checks |
| 5.5 Where does the error live? | [validation.md](../../skills/react-hook-form/references/validation.md) § Error shape, § Error lifetimes |
| 5.6 One `useForm` or several steps? | [step-form-per-step.md](../../skills/react-hook-form/references/rules/step-form-per-step.md) |
| 5.7 The form is slow | [reading-state.md](../../skills/react-hook-form/references/reading-state.md) § When the form renders too often |

---

## 5. Decision trees

### 5.4 Who owns the submission?

This is the boundary with [React - Forms and Actions](react-forms-and-actions.md). Getting it wrong produces forms with two owners, in which the execution order is no longer yours.

```
Do you need per-field validation, per-field errors, a dynamic array
of fields, or a multi-step form?
├── NO → React 19's native Actions are enough.
│         useActionState + <form action>. Fewer dependencies, less code.
│         → [React - Forms and Actions](react-forms-and-actions.md). Stop here.
└── YES → React Hook Form owns the CAPTURE.
    └── Where does the mutation happen?
        ├── Server Function / Server Action (Next.js, TanStack Start)
        │   → handleSubmit validates and, INSIDE it, you call the action.
        │     No <form action>. No bridge via useEffect.    RHF-BRIDGE-02
        ├── TanStack Query mutation (there is cache to invalidate)
        │   → handleSubmit calls mutateAsync.
        │     The mutation owns the optimism and the invalidation.  RHF-BRIDGE-04
        └── Isolated call, no cache and no RSC
            → handleSubmit calls the function and handles the return

NEVER both owners at the same time:
  <form action={serverAction} onSubmit={handleSubmit(...)}>   ❌
Pick one.  RHF-BRIDGE-01
```

> **What about RHF's own `<Form>`?** It exists, sends the HTTP request by itself and supports progressive enhancement — but it has been marked **BETA** since v7.44.0. While that holds, it is not this doc's default: use `<form onSubmit={handleSubmit(...)}>`. The legitimate exception is real progressive enhancement (the form needs to work before hydration), and then the cost of the beta is a conscious decision, recorded in the code.

---

## 6. Normative rules

Every `RHF-*` rule except `RHF-BRIDGE-01`, `-02`, `-04` and `-05` is one file in [references/rules/](../../skills/react-hook-form/references/rules/) of the `react-hook-form` skill, found by the `id` and `aliases` in its front matter; [SKILL.md](../../skills/react-hook-form/SKILL.md) step 3 indexes them by code shape. `RHF-BRIDGE-03` is [remote-values-option.md](../../skills/react-hook-form/references/rules/remote-values-option.md). The four bridge rules are in § 8.3, with the context that justifies them.

**Convention:** `MUST` / `NEVER` are normative. A violation is a bug, not a matter of style.

---

## 7. Skill contract

How a forms skill should consume this doc.

### What to load

```
ALWAYS:   the react-hook-form skill (SKILL.md, then the reference a step names)
          react-hook-form.md § 8.3 (bridge rules)   ← do not omit
          react-js.md § 6 (REACT-PURE-*, REACT-HOOK-*)

BEFORE deciding to use RHF:
          § 5.4 — native Actions may be enough
          react-forms-and-actions.md, if the tree points there

NEVER:    open a reference BEFORE you know you need it
```

> **Why § 8.3 is in ALWAYS.** The `RHF-BRIDGE-*` rules decide who owns the submission, where the remote data comes from and who owns the sending state. They apply **before** any field mechanics — `RHF-BRIDGE-03` in particular is the root cause of the most common mistake in an edit form (static `defaultValues` receiving data from `useQuery`).

### How to cite

Review findings cite the rule's ID and the file that holds it; they do not paraphrase:

> `RHF-PERF-01` — `watch()` without an argument in the root component re-renders the whole form on every keystroke. Use `useWatch` in the component that needs the value.
> See [perf-no-root-watch.md](../../skills/react-hook-form/references/rules/perf-no-root-watch.md).

### Invariants the skill must enforce

1. **Decide before installing.** § 5.4 comes before any code. RHF is the right answer for a complex form, not for every form.
2. **Verify before asserting.** If an API is not in [api-useform.md](../../skills/react-hook-form/references/api-useform.md) or [api-fields.md](../../skills/react-hook-form/references/api-fields.md), it was not verified. Consult the source and update the reference — do not invent behavior.
3. **The source wins.** A divergence between this note and react-hook-form.com is a bug in this note.
4. **React rule before RHF rule.** A violation of `REACT-PURE-*` or `REACT-HOOK-*` takes precedence: RHF suspends none of them.
5. **One owner per submission.** `RHF-BRIDGE-01` is the rule that saves the most debugging.
6. **Do not optimize without measuring.** The order in [reading-state.md](../../skills/react-hook-form/references/reading-state.md) § When the form renders too often is mandatory.

### When creating a new skill

Derive it from the `react-hook-form` skill's references, not from this note, and record at the start of the skill which reference is its source, so that updates propagate.

---

## 8. Bridges to the stack

The `react-hook-form` skill is pure RHF, faithful to the source. In my stack (TanStack Router, TanStack Query, TanStack Start, Tailwind CSS, TypeScript) several raw practices change owner.

| Problem | Raw practice | What to use in the stack |
| --- | --- | --- |
| Filling the form with remote data | static `defaultValues` after fetch | `values` + `resetOptions: { keepDirtyValues: true }` · `RHF-BRIDGE-03` |
| Sending the mutation | `fetch` inside `onSubmit` | TanStack Query's `mutateAsync` inside `handleSubmit` |
| Invalidating cache after saving | manual | `invalidateQueries` in the mutation — |
| Optimistic update | `useOptimistic` | Query's optimistic mutation — |
| Wizard state across routes | global store | the Router's typed search params — skill `tanstack-router` |
| Boundary validation | manual `if` | the same Zod schema on client and server — |
| Server error in the UI | loose `alert`/toast | `setError` on the field or in `root.serverError` · `RHF-ERR-02` |

### Who disables the button: `isSubmitting` or `isPending`?

Both exist when `handleSubmit` calls `mutateAsync`, and **they have different durations**:

| Signal | Whose | Ends when |
| --- | --- | --- |
| `formState.isSubmitting` | RHF | the `onSubmit` Promise resolves |
| the mutation's `isPending` | TanStack Query | the mutation resolves **and**, if the callbacks return the invalidation Promise (`TSQ-MUT-02`), after the refetch |

Choosing `isSubmitting` re-enables the button while the list still shows stale data — which is exactly the double click `TSQ-MUT-02` exists to prevent.

**Rule:** when there is a mutation with invalidation, **the owner is `isPending`**. `isSubmitting` is only enough in a form with no cache to invalidate. Never combine the two in an `||` — that is not defensive redundancy, it is two owners for the same state. (The pattern is analogous to `REACT-FORM-07`'s, but that rule is about optimism; do not cite it for submission state.)

| ID | Rule | Severity |
| --- | --- | --- |
| `RHF-BRIDGE-05` | With a mutation that invalidates cache, the submission state in the UI **MUST** come from the mutation's `isPending`, not from `formState.isSubmitting`. | medium |

### 8.1 RHF × Server Actions

The pattern is the one from the official documentation itself (*Advanced Usage* section), and the non-obvious point is the **absence** of a bridge: no `useEffect` observing the action's state to touch the form.

```tsx
'use client'

import { useActionState, useId } from 'react'
import { useForm } from 'react-hook-form'
import { zodResolver } from '@hookform/resolvers/zod'
import { createTopic } from './actions'   // 'use server'
import { topicSchema } from './schema'

export function NewTopic() {
  const [state, dispatch, isPending] = useActionState(createTopic, null)
  const id = useId()
  const { register, handleSubmit, setError, formState: { errors } } = useForm({
    resolver: zodResolver(topicSchema),
    defaultValues: { title: '' },
  })

  // RHF validates; only then is the action dispatched. A single owner. RHF-BRIDGE-01
  // startTransition is mandatory: the dispatch comes from outside <form action>. REACT-FORM-04
  return (
    <form onSubmit={handleSubmit((data) => startTransition(() => dispatch(data)))}>
      <label htmlFor={`${id}-title`}>Title</label>
      <input
        {...register('title')}
        id={`${id}-title`}
        aria-invalid={errors.title ? true : undefined}
        aria-describedby={errors.title ? `${id}-title-error` : undefined}
      />
      {errors.title && (
        <p id={`${id}-title-error`} role="alert">{errors.title.message}</p>
      )}

      {/* state and isPending are read directly in the JSX — no useEffect */}
      {state?.error && <p role="alert">{state.error}</p>}
      <button disabled={isPending}>{isPending ? 'Saving…' : 'Save'}</button>
    </form>
  )
}
```

Three decisions in the example:

- **`handleSubmit` wraps `dispatch`**, not the other way around. The action only runs after client validation passes — that is what makes having RHF there meaningful.
- **`state` and `isPending` are consumed directly in the JSX.** Copying them into the form via `useEffect` creates a second state that diverges; the official doc says explicitly that this bridge is not needed.
- **A field error coming from the server is the only thing that goes back to RHF**, via `setError` — and that is legitimate synchronization with an external system, not state derivation.

The Server Function is still a public endpoint: it always validates and authorizes. `REACT-RSC-06`, and.

### 8.2 RHF × TanStack Query

```tsx
const { mutateAsync, isPending } = useMutation({
  mutationFn: saveProfile,
  onSuccess: () => queryClient.invalidateQueries({ queryKey: ['profile'] }),
})

const onSubmit = handleSubmit(async (data) => {
  try {
    await mutateAsync(data)
  } catch (e) {
    // the expected error goes back to the form; it is not thrown.  RHF-ERR-03
    setError('root.serverError', { message: messageFrom(e) })
  }
})
```

**Who owns what:** the form owns capture and validation; the mutation owns sending, cache and optimism. Stacking optimism in the form and in the mutation produces two sources of truth diverging — `RHF-BRIDGE-04`, and.

**Filling with server data** is not `defaultValues`: `RHF-BRIDGE-03`, [remote-values-option.md](../../skills/react-hook-form/references/rules/remote-values-option.md).

### 8.3 Bridge rules

| ID | Rule | Severity |
| --- | --- | --- |
| `RHF-BRIDGE-01` | The submission **MUST** have a single owner: `handleSubmit` **or** `<form action>`, never both on the same `<form>`. | high |
| `RHF-BRIDGE-02` | With a Server Action, the dispatch **MUST** be called from inside `handleSubmit`; the action's state is **NEVER** copied into the form via `useEffect`. | medium |
| `RHF-BRIDGE-04` | An optimistic update over a remote cache **NEVER** belongs to the form — it belongs to the mutation. **Canonical**, with no equivalent in the React corpus; `REACT-FORM-07` (that `useOptimistic` is not a source of truth) deals with something else and is never cited in its place. | medium |
