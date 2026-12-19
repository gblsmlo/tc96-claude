---
description: "Worked example: a review of a dialog from probes to the report."
---

# Worked example — the Record Dialog of tc96-parttens

## Contents

- [Step 1 — scope and probes](#step-1--scope-and-probes)
- [Step 2 — reading](#step-2--reading)
- [Step 3 — the decision tables](#step-3--the-decision-tables)
- [Step 4 — the report](#step-4--the-report)
- [What this example shows](#what-this-example-shows)

Scope: `packages/ui/src/patterns/records/dialog` (13 `.ts`/`.tsx` files). The review reads; it writes nothing.

---

## Step 1 — scope and probes

```
$ bash scripts/review.sh packages/ui/src/patterns/records/dialog

== blocking (0 lead(s))
== high (5 lead(s))
   REACT-PERF-01   .../hooks/use-record-draft.ts:2                          [rules-of-react]
   REACT-RSC-03    .../components/dialog-shell.tsx:-                         [rules-of-react]
   REACT-RSC-03    .../composition/record-dialog/record-dialog-create-more.tsx:-  [rules-of-react]
   REACT-RSC-03    .../composition/record-dialog/record-dialog-headline.tsx:-     [rules-of-react]
   REACT-RSC-03    .../composition/record-dialog/record-dialog.tsx:-         [rules-of-react]
== medium (1 lead(s))
   REACT-HK-03     .../composition/record-dialog/record-dialog.tsx:26        [hook]
```

No probe sees the finding below: it comes from reading. The `react-hook` hit on line 26 is a lead to check against the decision tables.

## Step 2 — reading

Line 60 of `record-dialog.tsx`: `const { pending, run } = useSettledAction(...)` sits inside `RecordDialog`. `RecordDialogCreateMore` is rendered by the consumer through `footerStart` (`core.ts:17`, `AGENTS.md:55`) and takes `disabled` as a prop, so it stays enabled while the dialog saves: the state that says "saving" has no owner that every part reads. The notes put the submission state in one provider over the dialog boundary: `REACT-FRM-01`, placed by `REACT-BP-34`.

Line 26: `useModifierHint` calls `setApple` in an Effect that depends on `enabled`. The hook probe reads it as "reset state through an Effect on a dependency". The code does something else: it reads `navigator.userAgent`, which does not exist on the server, and adjusts after mount. `REACT-DOM-03` says render never branches on `typeof window`, and the Effect is the way to adjust after the first render.

## Step 3 — the decision tables

| Lead | Table consulted | Result |
| --- | --- | --- |
| line 60: `REACT-BP-34`, `REACT-FRM-01` | `react-form/references/precedence.md`: the provider exposes `isPending` and never copies remote data | holds: `pending` is local submit state, not remote data |
| line 26: `REACT-HK-03` | `REACT-DOM-03` in [React - Rendering and Entrypoints](../../../docs/react/react-rendering-and-entrypoints.md) § 1 | dropped: the Effect is what `REACT-DOM-03` asks for |

## Step 4 — the report

```markdown
## React review — packages/ui/src/patterns/records/dialog

**Scope:** 13 files, read from `packages/ui/src/patterns/records/dialog`
**Environment:** react 19 · React Compiler absent · lint net Biome+react domain · StrictMode not in scope

### High (1)

[HIGH] `REACT-BP-34` — packages/ui/src/patterns/records/dialog/composition/record-dialog/record-dialog.tsx:60
`pending` lives in `useSettledAction` inside `RecordDialog`, so `RecordDialogCreateMore` stays enabled while the dialog saves.
Source: react-best-practices.md § 3.2 · Owner of the fix: tc96:react-best-practices

[HIGH] `REACT-FRM-01` — packages/ui/src/patterns/records/dialog/composition/record-dialog/record-dialog.tsx:60
The submission state has no owner that every part of the form reads; the control that changes the outcome sits outside it.
Source: react-form-authoring.md § 3 · Owner of the fix: tc96:react-form

### Dropped by a decision

- `REACT-HK-03` at record-dialog.tsx:26 (`useModifierHint`, probe of react-hook): `REACT-DOM-03` makes the Effect correct; the hook reads `navigator`, which a render must not branch on.

### Not verified

- the stories and tests of the pattern were not in the scope.

Verdict: request changes
```

## What this example shows

- Two IDs on one line are two findings only when each rule is broken in its own way: `REACT-BP-34` places the state, `REACT-FRM-01` says who owns "saving".
- A probe hit is dropped when a rule of the notes makes the code correct, and the report says so in one line.
- No finding carries a replacement line: the owner skill and the note section are the way to the fix.
