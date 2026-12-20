---
title: React - Form Authoring
description: Decisions around a form: native form or library, who owns the saving state, reading data, settling a submit, reset, with the REACT-FRM rules.
defines: REACT-FRM
tags:
  - react
  - forms
  - agent-context
verified-at: 2026-11-30
docs:
  - https://react.dev/reference/react/useActionState
---

# Form Authoring

## Contents

- [1. How to use this note](#1-how-to-use-this-note)
- [2. Triage: native form or React Hook Form](#2-triage-native-form-or-react-hook-form)
- [3. Who owns submission state](#3-who-owns-submission-state)
- [4. Reading the form's data](#4-reading-the-forms-data)
- [5. Validation and server errors](#5-validation-and-server-errors)
- [6. Settling a submit](#6-settling-a-submit)
- [7. Reset and controlled inputs](#7-reset-and-controlled-inputs)
- [8. Conflicts with the stack](#8-conflicts-with-the-stack)
- [9. Open gaps](#9-open-gaps)

The decisions around a form that no existing note owns: who owns the "saving" state, when the form's data is read, how a submit settles and what a reset really resets. Each rule ends with a **Bridge** to the skill that implements it.

**One rule, one home.** A rule that already has an ID elsewhere is cited, never restated. Only rules with no home get a `REACT-FRM-*` ID, declared here and nowhere else.

Native form: [React - Forms and Actions](react-forms-and-actions.md) (`REACT-FORM-*`) · React Hook Form: the `react-hook-form` skill (`RHF-*`) and [React Hook Form](react-hook-form.md) for the bridges · Entry: [React.js](react-js.md)

---

## 1. How to use this note

- **Triage first** (§ 2). Rules in §§ 3 to 7 hold for both paths; the mechanics of each path stay in its own note.
- **Cite, do not copy.** `REACT-ASYNC-09`, `RHF-ERR-*`, `RHF-STATE-02` and `RHF-BRIDGE-*` are cited where they apply (§ 5, § 7). Never cite an alias from [React.js](react-js.md) § 6.2.
- **Not here:** remote data (`tanstack-query`), a schema shared with the API (`elysia-schema`; a table's generated schemas: `DRZ-ZOD-*`, `drizzle-zod`), writing generic Hooks, render cost, a verdict on a diff.

---

## 2. Triage: native form or React Hook Form

| The form needs… | Tool |
| --- | --- |
| none of: cross-field validation, conditional fields, a dynamic list | native form: `<form action>`, `FormData`, `useActionState` |
| at least one of them | React Hook Form |

The cut is the one already written in [React Hook Form](react-hook-form.md) § 5.4, [React - Forms and Actions](react-forms-and-actions.md) § 6 and [React - Patterns](react-patterns.md) § 4. The `react-hook-form` skill's Step 0 lists five triggers (per-field validation while typing, per-field errors, a dynamic array, several steps, dependency between fields); that list stands, and a form that hits none of them is native. Record the decision in one sentence naming the trigger.

> **Bridge:** `react-hook-form` — Step 0 and the `RHF-*` mechanics once the answer is RHF. Native path: `REACT-FORM-01`, `REACT-FORM-02`, `REACT-FORM-04`, `REACT-FORM-05`.

---

## 3. Who owns submission state

| ID | Rule | Severity |
| --- | --- | --- |
| `REACT-FRM-01` | The submission state ("saving") **MUST** have one owner that every part of the form reads: a dedicated provider over the dialog or form boundary (`REACT-BP-34`). A part that renders a control which changes the outcome **NEVER** receives that state by prop drilling, and **NEVER** lives outside the owner's boundary. | high |

A part rendered in a footer or a toolbar is not nested in the component that holds `pending`, so it cannot read it. The result is a control that stays enabled while the form is saving.

```tsx
// Wrong — `pending` lives inside RecordDialog (useSettledAction);
// the footer part never gets `disabled` while saving
function RecordDialog() {
  const { pending, run } = useSettledAction(save)
  return (
    <Dialog>
      <RecordDialogFields disabled={pending} />
      <RecordDialogFooter>
        <RecordDialogCreateMore checked={createMore} onCheckedChange={setCreateMore} />
      </RecordDialogFooter>
    </Dialog>
  )
}

// Correct — the provider owns `state.pending`; every part reads it
function RecordDialog() {
  return (
    <RecordDialogProvider>
      <Dialog>
        <RecordDialogFields />
        <RecordDialogFooter>
          <RecordDialogCreateMore />
        </RecordDialogFooter>
      </Dialog>
    </RecordDialogProvider>
  )
}

function RecordDialogCreateMore() {
  const { state, actions } = useRecordDialog()
  return (
    <Checkbox
      checked={state.createMore}
      onCheckedChange={actions.setCreateMore}
      disabled={state.pending}
    />
  )
}
```

With React Hook Form the owner is still one: `RHF-BRIDGE-01` (one submission owner per `<form>`) and `RHF-BRIDGE-05` (with a mutation that invalidates a cache, `isPending` is the state). This rule says that whoever the owner is, the parts read it from one place. With a native form, `useFormStatus` (`REACT-FORM-05`) covers descendants of the `<form>` only; a part outside the `<form>` needs the provider.

> **Bridge:** `react-best-practices` — the provider and where it sits (`REACT-BP-34`, `REACT-PAT-02`). `tanstack-query` — the mutation's `isPending` is what the provider exposes; remote data never goes into it (`REACT-PAT-03`).

---

## 4. Reading the form's data

| ID | Rule | Severity |
| --- | --- | --- |
| `REACT-FRM-02` | A submit handler **MUST** read the form's data (`new FormData(event.currentTarget)`, element values) before its first `await`. `event.currentTarget` is `null` after it; **NEVER** read it later. | high |

```tsx
// Wrong — currentTarget is null after the await
async function onSubmit(event: React.FormEvent<HTMLFormElement>) {
  event.preventDefault()
  await ensureSession()
  const data = new FormData(event.currentTarget)
  await save(data)
}

// Correct — read first, then await
async function onSubmit(event: React.FormEvent<HTMLFormElement>) {
  event.preventDefault()
  const data = new FormData(event.currentTarget)
  await ensureSession()
  await save(data)
}
```

With `<form action>` React passes the `FormData` to the action as its argument and prevents the default itself (`REACT-FORM-01`); the rule matters for `onSubmit`, and for the `useActionState` reducer only if it reads a ref or an element instead of its `FormData` argument.

> **Bridge:** `react-hook-form` — `handleSubmit` hands the values over; the rule is for handlers that read the DOM.

---

## 5. Validation and server errors

No new ID: both halves have a home.

- **Expected error is state, never thrown.** `REACT-ASYNC-09` is the rule. With RHF, `RHF-ERR-03` forbids the throw from `onSubmit`.
- **Mapping to a field.** With RHF, `RHF-ERR-02` (a field error on the field, one with no field in `root.serverError`) and `RHF-ERR-04` (survive revalidation). With a native form, the error comes back in the action's state, keyed by field name, and each field renders its own; no existing ID states the keying, see § 9.
- **Server validates again.** Client validation never replaces the server's (`REACT-RSC-06`). The shared schema is `elysia-schema` / `DRZ-ZOD-*`; RHF wiring is `RHF-VAL-04`.

```tsx
// Wrong — a 409 becomes an exception and takes the form down
async function onSubmit(values: Values) {
  const res = await save(values)
  if (res.status === 409) throw new Error('Email already used')
}

// Correct — RHF: the error is form state
async function onSubmit(values: Values) {
  const res = await save(values)
  if (res.status === 409) setError('email', { type: 'server', message: 'Email already used' })
}
```

> **Bridge:** `react-hook-form` — `RHF-ERR-*`. `elysia-schema` and `DRZ-ZOD-*` — the schema both sides share. `tanstack-query` — a mutation's `onError` hands the error to the form; it does not throw it.

---

## 6. Settling a submit

| ID | Rule | Severity |
| --- | --- | --- |
| `REACT-FRM-03` | A submit **MUST** settle explicitly. Success closes the form or resets it; failure keeps the values and returns focus to the submit control when it had focus. While submitting, every control that changes the outcome is disabled (fields, toggles, selects, attachments), **NEVER** only the buttons. | medium |

```tsx
// Wrong — the buttons are disabled, the "create more" toggle can still flip the outcome
<Button disabled={pending}>Save</Button>
<Checkbox checked={createMore} onCheckedChange={setCreateMore} />

// Correct — everything that changes the outcome is disabled together
<Button disabled={state.pending}>Save</Button>
<Checkbox checked={state.createMore} onCheckedChange={actions.setCreateMore} disabled={state.pending} />
```

Closing on success and keeping the values on failure is the same split `RHF-STATE-02` and `RHF-STATE-02` make for a reset: a signal of real success, never the absence of an exception.

> **Bridge:** `react-hook-form` — `RHF-STATE-02`, `RHF-STATE-02`. `tanstack-query` — the mutation's `isSuccess` and `isError` are the settle signal.

---

## 7. Reset and controlled inputs

| ID | Rule | Severity |
| --- | --- | --- |
| `REACT-FRM-04` | `form.reset()` on the DOM element **NEVER** resets a controlled input (one with `value=`): its state lives in React. A controlled field **MUST** reset its own state on success. | medium |

```tsx
// Wrong — the DOM resets, the controlled input keeps its state and shows the old text
const [title, setTitle] = useState('')
<input name="title" value={title} onChange={(e) => setTitle(e.target.value)} />
// after success:
event.currentTarget.reset()

// Correct — the field resets the state it owns
// after success:
setTitle('')
```

With React Hook Form, `reset()` is the library's (`RHF-STATE-02`), not the element's; this rule is for the native element's `reset()` and for state held outside RHF.

> **Bridge:** `react-hook-form` — `RHF-STATE-02` (when to call `reset`). Native path: `REACT-FORM-02` (uncontrolled fields read through `FormData`).

---

## 8. Conflicts with the stack

| Topic | Winner |
| --- | --- |
| remote data a form edits | `tanstack-query`; never copied into form state as static defaults (`RHF-BRIDGE-03`) |
| shape of the validation schema | `elysia-schema` / `DRZ-ZOD-*`; the form consumes it |
| RHF mechanics (`register`, `Controller`, `formState`) | `react-hook-form` |
| who owns the submission | `RHF-BRIDGE-01`, `RHF-BRIDGE-05`; `REACT-FRM-01` says only that all parts read the one owner |

---

## 9. Open gaps

- **Native field-level server errors.** `REACT-ASYNC-09` says the error is state; no ID states that a native form keys the returned errors by field `name`. Not given an ID in this note.
- **Focus return on failure** (`REACT-FRM-03`) is an accessibility practice this note did not verify against react.dev.
- **`event.currentTarget` after `await`** (`REACT-FRM-02`) follows from React's event handling (the property is only set during dispatch); react.dev does not state it for forms. Treat as evidence-based, confirm with a test.
