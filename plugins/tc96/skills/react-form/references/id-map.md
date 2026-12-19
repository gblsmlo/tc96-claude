---
generated-by: .claude/skills/react-form/scripts/generate-id-map.sh
description: Where each rule this skill cites is declared: ID to note and section. A router, never a copy of the rule.
generated-at: 2026-11-30
---

# ID map: where each rule this skill cites lives

Regenerate with `bash .claude/skills/react-form/scripts/generate-id-map.sh`.

## Aliases: never cite one

From [React.js](../../../docs/react/react-js.md) § 6.2. Cite the canonical ID; an alias in a finding is an invalid finding.

| Principle | Canonical | Aliases |
| --- | --- | --- |
| A derivable value never becomes state | `REACT-PAT-01` | `REACT-STATE-03`, `REACT-EFFECT-04` |
| An expected error is state, not an exception for a boundary | `REACT-ASYNC-09` | `REACT-PAT-07`, `REACT-FORM-03` |
| A Server Function validates and authorizes at the boundary | `REACT-RSC-06` | `REACT-PAT-09`, `REACT-FORM-08` |
| `'use client'` as low as possible | `REACT-RSC-03` | `REACT-PAT-08` |
| Props and state are never mutated | `REACT-PURE-03` | `REACT-STATE-02` |

## Index

| ID | Note | Section |
| --- | --- | --- |
| `REACT-ASYNC-09` | [React - Suspense and Async](../../../docs/react/react-suspense-and-async.md) | 4. Error Boundaries |
| `REACT-BP-34` | [React - Best Practices](../../../docs/react/react-best-practices.md) | 3. Composition |
| `REACT-FORM-01` | [React - Forms and Actions](../../../docs/react/react-forms-and-actions.md) | 2. `<form action>` |
| `REACT-FORM-02` | [React - Forms and Actions](../../../docs/react/react-forms-and-actions.md) | 2. `<form action>` |
| `REACT-FORM-04` | [React - Forms and Actions](../../../docs/react/react-forms-and-actions.md) | 3. `useActionState` |
| `REACT-FORM-05` | [React - Forms and Actions](../../../docs/react/react-forms-and-actions.md) | 4. `useFormStatus` |
| `REACT-FRM-01` | [React - Form Authoring](../../../docs/react/react-form-authoring.md) | 3. Who owns submission state |
| `REACT-FRM-02` | [React - Form Authoring](../../../docs/react/react-form-authoring.md) | 4. Reading the form's data |
| `REACT-FRM-03` | [React - Form Authoring](../../../docs/react/react-form-authoring.md) | 6. Settling a submit |
| `REACT-FRM-04` | [React - Form Authoring](../../../docs/react/react-form-authoring.md) | 7. Reset and controlled inputs |
| `REACT-PAT-02` | [React - Patterns](../../../docs/react/react-patterns.md) | 2. State ownership and placement |
| `REACT-PAT-03` | [React - Patterns](../../../docs/react/react-patterns.md) | 2. State ownership and placement |
| `REACT-RSC-06` | [React - Server Components and Directives](../../../docs/react/react-server-components-and-directives.md) | 3. `'use server'` |
| `RHF-BRIDGE-01` | [React Hook Form](../../../docs/react/react-hook-form.md) | 8. Bridges to the stack |
| `RHF-BRIDGE-03` | [remote-values-option.md](../../react-hook-form/references/rules/remote-values-option.md) | Rule |
| `RHF-BRIDGE-05` | [React Hook Form](../../../docs/react/react-hook-form.md) | 8. Bridges to the stack |
| `RHF-ERR-02` | [err-server-error-setError.md](../../react-hook-form/references/rules/err-server-error-setError.md) | Rule |
| `RHF-ERR-03` | [err-catch-expected.md](../../react-hook-form/references/rules/err-catch-expected.md) | Rule |
| `RHF-ERR-04` | [err-root-survives.md](../../react-hook-form/references/rules/err-root-survives.md) | Rule |
| `RHF-STATE-02` | [state-reset-after-submit.md](../../react-hook-form/references/rules/state-reset-after-submit.md) | Rule |
| `RHF-STATE-09` | [state-reset-after-submit.md](../../react-hook-form/references/rules/state-reset-after-submit.md) | alias of `RHF-STATE-02` |
| `RHF-VAL-04` | [val-derive-form-type.md](../../react-hook-form/references/rules/val-derive-form-type.md) | Rule |
