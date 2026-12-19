---
description: Who owns the saving state when a form and a mutation both report it.
---

# Who owns the submission state

With TanStack Query in the flow there are **two** states saying "it is saving": the form's own
(`formState.isSubmitting` in React Hook Form, `isSubmitting` of `form.Subscribe` in TanStack Form) and
`isPending` (the mutation). Pick one and use the **same** one across the whole screen — button, text,
`disabled`, spinner.

| Situation | Owner | Why |
| --- | --- | --- |
| `handleSubmit` does `await mutateAsync(...)` and is the only write path | `isSubmitting` | it covers the entire `await`, including the refetch if the callback returns the Promise (`TSQ-MUT-02`) |
| The same mutation fires from elsewhere (retry, another screen, optimism) | `isPending` | the state belongs to the mutation; the form is just one of the triggers |
| TanStack Form: `onSubmit` does `await mutateAsync(...)` and is the only write path | the form's `isSubmitting`, read through `form.Subscribe` with a selector | it is `true` while the promise `onSubmit` returns is pending, so `onSubmit` must return it; the read is `../../tanstack-form/references/rules/state-subscribe-with-selector.md`, the submit call `../../tanstack-form/references/rules/submit-handle-submit.md` |
| TanStack Form: the same mutation fires from elsewhere | `isPending` | same as the second row |
| A Server Function with `useActionState` | `useActionState`'s `isPending` | the form library's `isSubmitting` is not read |

**Do not write `disabled={isSubmitting || isPending}`.** It looks defensive and it is the symptom that
nobody decided: the two diverge between the end of the `await` and the end of the invalidation, and the button
flickers or unlocks early.

The precedent is `REACT-FORM-07` — when two layers describe the same state, one is the
truth and the other is noise. It is the same mistake `RHF-BRIDGE-04` forbids for **optimism**,
applied to the **waiting** state; they are distinct rules and citable separately.

**Leave the choice recorded next to the handler**, in one line. Probe 11 in `rhf-probes.sh`
looks for exactly the `||` that appears when it was not made.

This file chooses **which** state is the owner; `REACT-FRM-01` decides **how** every part of the form
reads it (one provider over the form boundary, no prop drilling). Both hold at once.

---

## Related

- `../../react-hook-form/references/api-useform.md` — what `isSubmitting` covers in React Hook Form
- `../../tanstack-form/references/api-form.md` — what `isSubmitting` covers in TanStack Form
- `tanstack-query` — what the write made stale in the cache
- `tasks.md` § 5 — submitting
