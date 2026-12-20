---
name: react-form
description: 'Writes or fixes React 19 forms and how they submit (native <form action> with useActionState, useFormStatus and useOptimistic, or React Hook Form with the Zod resolver submitting through a Server Action or a TanStack Query mutation), against the REACT-FORM, REACT-FRM and RHF-BRIDGE rules it holds. Use whenever a change or bug is about a form, even if no library is named: a form that clears what was typed after a server error, a "Saving…" state that never shows, a toggle that stays enabled while saving, an edit form that is empty on first load, a form action that never runs, an optimistic comment that disappears, a 409 that takes the whole form down, server errors to show next to each field. Not for a review (react-review), the mutation and its cache (tanstack-query), the schema itself (zod) or the server route (elysia).'
version: 1.0.0
defines: [REACT-FORM, REACT-FRM, RHF-BRIDGE]
rules:
  - REACT-RSC@^1
  - REACT-PAT@^1
  - TSQ-MUT@^1
  - SCH@^1
---

# react-form

Write or fix a form and the way it submits, on React 19. The rules are below;
the API comes from [react.dev](https://react.dev/reference/react-dom/components/form)
and [react-hook-form.com](https://react-hook-form.com/docs); the setup and the
version line are in [React](../../docs/stack/typescript/react.md) §§ 3 and 4.
The code that applies the rules is in [examples](references/examples.md).

## Stops and hand-overs

| Case | Do |
| --- | --- |
| `react` below 19 | Stop: `<form action>`, `useActionState`, `useFormStatus` and `useOptimistic` do not exist. Ask before upgrading. |
| Review, audit, "is this form right" with no change asked | The skill `react-review`. |
| Components, hooks, effects or state that are not about the form; where a `'use server'` file sits | The skill `react`. |
| A large form that renders too often | The skill `react-performance`. |
| The mutation itself: its cache writes, invalidation, optimistic cycle | The skill `tanstack-query` (`TSQ-MUT-*`); the call inside `handleSubmit` stays here. |
| The schema itself: coercion of form text, refinements, messages | The skill `zod`; the parse in the action and the resolver stay here. |
| The server route the form posts to | The skill `elysia`. |
| React Hook Form mechanics past these bridges (`Controller`, `useFieldArray`, `useWatch`, validation modes) | No skill holds them: follow react-hook-form.com and note it under `Open`. |
| A package to install or a version to change | Ask first. |

## Steps

1. **Version and project rules.** Read the installed `react`,
   `react-hook-form` and `@hookform/resolvers` (`bun pm ls`, else the
   lockfile). A project file with `defines:` for one of this skill's prefixes
   (`grep -rlE "^defines:.*(REACT-FORM|REACT-FRM|RHF-BRIDGE)" docs`) wins over
   this skill; say so under `Open`.
2. **Scope.** The form asked for, the action or mutation it submits through,
   the schema it parses, every part that reads its pending state (a footer, a
   toolbar, a dialog), and their tests.
3. **Decide before writing.**
   - Native or React Hook Form: native `<form action>` over `useActionState`
     unless the form needs validation while typing, a dynamic list of fields,
     several steps or a field that depends on another. Record the trigger in
     one sentence.
   - Who submits: native, the action; React Hook Form, `handleSubmit`, which
     calls a Server Action's dispatch (`RHF-BRIDGE-02`), a mutation's
     `mutateAsync` when there is a cache to invalidate (`RHF-BRIDGE-05`), or a
     plain call otherwise. React Hook Form's `<Form>` component is beta: only
     for a form that must work before hydration, with the reason in the code.
   - Schema: one schema per shape, shared by the client and the server
     (`SCH-04`); the server parses again (`REACT-RSC-06`).
   - Failures: list the ones the form shows, and the field each lands on
     (`REACT-FORM-03`).
4. **Apply the rules below.** Open the section of
   [examples](references/examples.md) that matches the change (schema, action,
   native form, optimistic list, React Hook Form over a Server Action or over a
   mutation, tests) and follow its shape. A departure the project requires
   goes under `Open` with its reason.
5. **Tests.** Each form has a test where the submit fails and the values
   typed stay with the error on its field, one where it succeeds and the form
   resets or closes, and, when the request is slow, one that checks every
   control is disabled until it settles. With a mutation that invalidates,
   that check holds until the refetch is back.
6. **Prove it.**

   | Check | Passes when |
   | --- | --- |
   | the changed test files, one by one (`bun test ./<path>.test.tsx`, or the project's runner) | exit 0 |
   | `scripts.typecheck`, else `bunx tsc --noEmit` | exit 0 |
   | `scripts.lint` | exit 0 |

   Cannot run: `Not run`.

## Rules

Each rule: the kind (a project **decision**, or a **trap** that fails
silently, only with real data or only under load), the rule, and why.

### Native forms and Actions (`REACT-FORM-*`)

- **`REACT-FORM-02`** trap. Every field the action reads has a `name`, and the action reads it by that name. Why: `FormData` is keyed by `name`; a field without one is left out with no error, so an optional field saves empty.
- **`REACT-FORM-03`** trap. An action returns every failure the form can show as state: validation, 409, 404, 403, a 5xx and a network failure, keyed by field `name` when it is about one field; only an unexpected error throws. Why: a throw cancels the queued dispatches and hands the form to the nearest Error Boundary, which unmounts it with what the user typed.
- **`REACT-FORM-04`** trap. A `useActionState` dispatch from outside `<form action>` (`onSubmit`, `handleSubmit`, a click) runs inside `startTransition`. Why: outside a Transition `isPending` does not update, and React only logs an error in development.
- **`REACT-FORM-05`** trap. `useFormStatus` is called in a component rendered inside the `<form>`, never in the one that renders it; a component that already holds `isPending` from `useActionState` reads that instead. Why: the hook reads an ancestor form, so in the form's own component `pending` is always `false`.
- **`REACT-FORM-07`** trap. `useOptimistic` only shows: before the Action ends it writes the real value (the state passed to `useOptimistic`) inside `startTransition`, and nothing reads the optimistic value to decide or submit. Why: when the Action ends React drops the optimistic state and renders the value, so an item the Action did not write disappears.

### Submitting and resetting (`REACT-FRM-*`)

- **`REACT-FRM-03`** decision. A submit settles explicitly: success resets the form or closes it, failure keeps every value typed. While it is pending every control that changes the outcome is disabled (fields, toggles, selects, attachments; a `<fieldset disabled>` covers them), never only the buttons, and parts outside the `<form>` read the pending state from its one owner (`REACT-PAT-02`). Why: a toggle left enabled changes what is saved mid-request.
- **`REACT-FRM-04`** trap. A reset covers each kind of field: React's automatic reset after a `<form action>` and `form.reset()` touch only uncontrolled fields, and the automatic one runs after every action that does not throw, failures included. So the failure state carries the values typed and uncontrolled fields render them as `defaultValue`, and a controlled field (`value=`) clears its own state on success. Why: otherwise a failed submit wipes what was typed, and a successful one leaves the old text in controlled fields.

### React Hook Form bridges (`RHF-BRIDGE-*`)

- **`RHF-BRIDGE-01`** trap. A `<form>` has one submit owner: `onSubmit={handleSubmit(...)}` or `action`, never both. Why: `handleSubmit` calls `preventDefault`, so the action never runs and nothing reports it.
- **`RHF-BRIDGE-02`** decision. With a Server Action, `handleSubmit` validates and then dispatches inside `startTransition` (`REACT-FORM-04`); the action's state is read in the JSX, never copied into the form with `useEffect`. Why: the action runs only on input the resolver accepted, and a copy is a second state that drifts.
- **`RHF-BRIDGE-03`** trap. Remote data fills the form through `values` with `resetOptions: { keepDirtyValues: true }`, never through `defaultValues`. Why: `defaultValues` is read once at mount, so on a cold load the form stays empty, and a refetch without `keepDirtyValues` overwrites what the user is typing.
- **`RHF-BRIDGE-04`** decision. Optimism over data in the TanStack Query cache belongs to the mutation (`TSQ-MUT-10`), never to the form or to `useOptimistic`. Why: two layers of optimism are two sources of truth that disagree on rollback.
- **`RHF-BRIDGE-05`** decision. With a mutation that invalidates the cache, the pending state the form shows is the mutation's `isPending`, never `formState.isSubmitting` and never both in an `||`. Why: `isPending` lasts until the refetch (`TSQ-MUT-02`) whether the handler awaits `mutateAsync` (in `try/catch`, `TSQ-MUT-04`) or calls `mutate`; `isSubmitting` matches it only while `onSubmit` awaits.

## Report

```text
react-form write: <scope>: <n> files; react <version>, react-hook-form <version>
Form: <native | react-hook-form (trigger)> → <action | Server Action | mutation | call>
Failures: <failure> → <field | message>
Changed: <file:line> — <what> (<ID>)
Checks: <command> → <result>; Not run: <check, why>
Open: <questions; project rules that differ; files for react, tanstack-query, zod or elysia>
```
