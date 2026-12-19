---
name: react-hook-form
description: Writes, fixes and tests React Hook Form 7 code (useForm, register, Controller, field arrays, formState, zodResolver) with rules checked on 7.93.0. Not for native form vs RHF or submit ownership (react-form) or a verdict (react-review).
tags:
  - skill
  - react
  - forms
  - react-hook-form
  - zod
rules:
  - REACT-ASYNC
  - REACT-EFFECT
  - REACT-PAT
  - REACT-RSC
  - RHF-BRIDGE
---

# react-hook-form

Write or change the React Hook Form code of one task (a new form, a field
that does not submit, a re-render per keystroke, a resolver that rejects,
a field array, a wizard step), apply the rule each situation needs, prove
the change with the project's type check and tests, and report with the
rule IDs. The `RHF-*` rules and the library facts other skills cite live in
this skill's `references/`; the Zod side is always `zod-write`'s.

## References

Read the section a step names, whole, when the step is reached. Each rule
file in `references/rules/` has a front matter `id`, `aliases` (older IDs
that now point to it), `since:` (the first react-hook-form version where its
Good form works) and `docs:`.

| File | Holds | Read at |
| --- | --- | --- |
| [project.md](references/project.md) | which versions a project uses, the project's checks, the report, what needs the person's yes | step 1 (§§ 1-2), step 4 (§ 4), step 5 (§ 2), § Report (§ 3) |
| `references/rules/` | one rule per file: reason, Bad, Good, Notes; the index is step 3 | step 3 |
| [api-useform.md](references/api-useform.md) | `useForm` options, methods, `handleSubmit` outcomes, `formState`, with versions | step 4, for a name, a default or a version |
| [api-fields.md](references/api-fields.md) | `register`, `Controller` / `useController`, `FormProvider`, `useFieldArray`, `unregister` / `resetField` | step 4, for a field API |
| [reading-state.md](references/reading-state.md) | which read re-renders what; the order to follow when a form renders too often | step 2; entry "Too many renders" |
| [validation.md](references/validation.md) | the three validation layers, `zodResolver` options and error mapping, error shape and lifetimes, native validation | step 4, for validation or errors; entry "Fix a validation" |
| [typing.md](references/typing.md) | the three `useForm` generics, `FieldPath`, `Control`, typed context | step 4, for a type error |
| [testing-forms.md](references/testing-forms.md) | test setup with bun and happy-dom, what to test, a submit test, hook-level tests | step 5 |
| `scripts/rhf_version.py` | the check of project.md § 1 | step 1 |
| [Zod guides](../../docs/zod/README.md) | every `ZOD-*` rule; the schema itself is written as `zod-write` says | step 4, whenever a schema changes |
| project `docs/foundations/` and `docs/stack/` | the rules in force for the prefixes in `rules:`; the plugin note is the fallback | before the first step |

## When this skill stops or hands over

| Case | Do |
| --- | --- |
| A question only ("does `validate` run with a resolver?") | Find the rule in step 3 and answer from it with its ID; a question about an option, a default or a version is answered from api-useform.md or api-fields.md. Write nothing. |
| Native form or React Hook Form; who owns the submit (`handleSubmit` or `<form action>`, a server action, a mutation's pending state); close or reset after a submit | `react-form`, before this skill. |
| The schema itself (a field rule, a message, a transform, a cross-field refine) | `zod-write`; this skill wires it into the form. |
| A verdict on existing code, a PR or a diff | `react-review`. |
| A request another skill owns | The skill in § Related skills. |
| react-hook-form is not installed, or the task needs another version | Stop and ask as project.md § 4 says. |
| `tsconfig.json` is not strict, or missing | Do as project.md § 2 row 1 says. |
| `python3` is missing or older than 3.8 | Read the versions by hand, as the last rows of project.md § 1 say. |
| The project's doc for a prefix in `rules:` has another major version, or lists the rule in `local-changes` | Follow the project and report the difference. |

## Steps

Enter at the step the request needs; every entry starts with step 1.

| Request | Run |
| --- | --- |
| Write or change a form | steps 1 to 5, then § Report |
| Fix a field that does not submit, validate or update | step 1; find the symptom in step 3's table; steps 4 and 5; § Report |
| Too many renders | step 1; reading-state.md § When the form renders too often, in order; steps 4 and 5; § Report |
| Fix a validation or an error that does not show | step 1; validation.md § zodResolver and § Error lifetimes; steps 3 to 5; § Report |
| Write tests for an existing form | steps 1 and 5, then § Report |

1. **Read the project.** Run [project.md](references/project.md) § 1 on
   every file the task touches and § 2 on the project. Write down the four
   versions and the Zod API of each schema file.
2. **Decide how each field joins and how each value is read.** For each
   field: `register` or `Controller` by the component it renders
   ([RHF-CORE-03](references/rules/core-register-or-controller.md)). For
   each value the UI or an effect uses: the row of
   reading-state.md § Which read to use. A form that reaches this step has
   already been chosen over a native form (`react-form`).
3. **Pick the rules.** Read every rule whose row matches the code; the
   first column is what the code does or needs.

   | The code | Rule |
   | --- | --- |
   | calls `useForm` | [RHF-CORE-01](references/rules/core-default-values.md), [RHF-VAL-03](references/rules/val-mode.md) |
   | renders a `formState` property | [RHF-CORE-02](references/rules/core-read-formstate-in-render.md) |
   | reads form state in a child or under `FormProvider` | [RHF-STATE-01](references/rules/state-useformstate-nested.md) |
   | connects a component that is not a native input, or a native input through `Controller` | [RHF-CORE-03](references/rules/core-register-or-controller.md), [RHF-CORE-04](references/rules/core-no-double-registration.md) |
   | overrides `value` or `onChange` of `field` | [RHF-CTRL-01](references/rules/ctrl-spread-field-first.md), [RHF-CORE-06](references/rules/core-onchange-never-undefined.md) |
   | builds a reusable field component | [RHF-CTRL-07](references/rules/ctrl-fieldpath-name.md), [RHF-CTRL-03](references/rules/ctrl-one-usecontroller.md), [RHF-CTX-04](references/rules/ctx-control-prop-for-reusable.md), [RHF-CTRL-05](references/rules/ctrl-ref-reaches-element.md) |
   | writes a controlled field from outside its `render` | [RHF-CTRL-04](references/rules/ctrl-update-through-onchange.md) |
   | uses `useFormContext` | [RHF-CTX-03](references/rules/ctx-generic-usecontext.md), [RHF-CTX-02](references/rules/ctx-destructure-methods-in-deps.md) |
   | names fields (nested, arrays) | [RHF-REG-01](references/rules/reg-dot-notation.md), [RHF-REG-02](references/rules/reg-reserved-names.md) |
   | has a number or date input | [RHF-REG-03](references/rules/reg-coerce-dom-strings.md) |
   | shows a formatted value (currency, percent, mask) | [RHF-CTRL-09](references/rules/ctrl-two-way-transform.md), [RHF-CTRL-10](references/rules/ctrl-integer-smallest-unit.md), [RHF-CTRL-11](references/rules/ctrl-text-input-for-masks.md), [RHF-CTRL-12](references/rules/ctrl-suffix-outside-value.md), [RHF-CTRL-13](references/rules/ctrl-truncate-in-output.md) |
   | shows a field the user must not edit | [RHF-REG-05](references/rules/reg-disabled-vs-readonly.md) |
   | re-registers a field with different `register` rules | [RHF-REG-04](references/rules/reg-remove-rule-with-false.md) |
   | renders a label, an error message or a success message | [RHF-A11Y-01](references/rules/a11y-invalid-and-describedby.md), [RHF-A11Y-02](references/rules/a11y-alert-and-status.md), [RHF-A11Y-03](references/rules/a11y-label-every-field.md) |
   | lays fields out in columns or reorders them with CSS | [RHF-A11Y-04](references/rules/a11y-focus-order.md) |
   | has a schema, or needs one | [RHF-VAL-06](references/rules/val-no-rules-with-resolver.md), [RHF-VAL-01](references/rules/val-resolver-or-validate.md), [RHF-VAL-04](references/rules/val-derive-form-type.md) |
   | has a schema with a transform, a default, a coerce or a pipe | [RHF-VAL-02](references/rules/val-three-generics.md) |
   | compares two fields | [RHF-VAL-05](references/rules/val-cross-field-refine.md) |
   | checks a value against a server while the user types | [RHF-VAL-10](references/rules/val-async-field-check.md) |
   | calls `trigger` | [RHF-VAL-07](references/rules/val-trigger-scope.md) |
   | uses `shouldUseNativeValidation` or `progressive` | [RHF-VAL-08](references/rules/val-native-validation.md), [RHF-VAL-09](references/rules/val-progressive-not-native.md) |
   | handles a failure of the save call | [RHF-ERR-03](references/rules/err-catch-expected.md), [RHF-ERR-02](references/rules/err-server-error-setError.md), [RHF-ERR-04](references/rules/err-root-survives.md) |
   | shows a "saved" state | [RHF-ERR-05](references/rules/err-isvalid-not-acceptance.md) |
   | passes the `errors` option | [RHF-ERR-06](references/rules/err-stable-errors-option.md) |
   | logs or counts failed submits | [RHF-ERR-07](references/rules/err-invalid-callback-telemetry.md) |
   | resets after a submit | [RHF-STATE-02](references/rules/state-reset-after-submit.md) |
   | fills the form from a server or a store | [RHF-BRIDGE-03](references/rules/remote-values-option.md) |
   | writes a value from a child on mount | [RHF-STATE-03](references/rules/state-wait-isready.md) |
   | has an effect that reads `formState` | [RHF-STATE-04](references/rules/state-effect-deps-formstate.md) |
   | calls `setValue` on a nested object | [RHF-STATE-06](references/rules/state-setvalue-leaf.md) |
   | calls `getFieldState` | [RHF-STATE-08](references/rules/state-getfieldstate-subscribed.md) |
   | shows or hides a field by a condition | [RHF-STATE-10](references/rules/state-unregister-hidden-field.md), [RHF-STATE-11](references/rules/state-condition-in-schema.md), [RHF-STATE-12](references/rules/state-field-shouldunregister.md) |
   | renders from a watched value | [RHF-PERF-01](references/rules/perf-no-root-watch.md), [RHF-PERF-03](references/rules/perf-watch-not-in-deps.md) |
   | reacts to a change without UI (autosave, analytics) | [RHF-PERF-02](references/rules/perf-subscribe-for-effects.md), [RHF-STATE-05](references/rules/state-subscribe-cleanup.md) |
   | reads a value inside a handler | [RHF-PERF-04](references/rules/perf-getvalues-in-handlers.md) |
   | has a list of rows (`useFieldArray`) | [RHF-ARRAY-01](references/rules/array-key-field-id.md), [RHF-ARRAY-02](references/rules/array-object-entries.md), [RHF-ARRAY-03](references/rules/array-no-shouldunregister.md), [RHF-ARRAY-04](references/rules/array-complete-entries.md), [RHF-ARRAY-05](references/rules/array-one-hook-per-name.md), [RHF-ARRAY-06](references/rules/array-no-stacked-actions.md), [RHF-STATE-07](references/rules/state-replace-array.md) |
   | spans several steps | [RHF-STEP-01](references/rules/step-form-per-step.md), [RHF-STEP-03](references/rules/step-accumulator.md), [RHF-STEP-04](references/rules/step-validate-whole.md), [RHF-STEP-05](references/rules/step-filter-errors.md) |
   | sends the data to a server | [RHF-CORE-05](references/rules/core-server-revalidates.md) |

   An older ID in a finding or a comment (`RHF-CTRL-02`, `RHF-CTRL-06`,
   `RHF-CTRL-08`, `RHF-CTX-01`, `RHF-ERR-01`, `RHF-STATE-09`, `RHF-STEP-02`)
   is found in the `aliases` of the rule that now holds it.

4. **Write the change.** Write the Good form of each rule from step 3. Take
   an option, a default or a version from api-useform.md or api-fields.md,
   never from memory. Write each schema as `zod-write` says, in the Zod API
   step 1 found; wire it with `zodResolver` as validation.md § zodResolver
   says and type the form as typing.md says. On a react-hook-form older than
   a rule's `since:`, use the rule's Notes for an older form; with none, ask
   to upgrade as project.md § 4 says. A change to a field component shared
   by other forms asks first (project.md § 4).
5. **Prove it.**

   | Check | How | Passes when |
   | --- | --- | --- |
   | Types | the type check command of project.md § 2 | exit 0 |
   | Tests | a test per changed behaviour, written as testing-forms.md § What to test says, run with the test command of project.md § 2 | exit 0; and with the rule broken once (the `path` removed from the refine, `key={index}` back), the test for it fails; then restore the code |
   | Renders, when step 3 matched a `PERF` rule or the entry was "Too many renders" | the render-count test of testing-forms.md § Counting renders, or the React DevTools Profiler before and after | the component the rule moves the read away from renders fewer times than before |

   A check that cannot run goes into the report as `not run`, with why.

## Report

As [project.md](references/project.md) § 3 says.

## Related skills

| Situation | Skill |
| --- | --- |
| Native form or React Hook Form, who owns the submit, its pending state, settle and reset after it | `react-form` |
| The schema: field rules, messages, transforms, cross-field refines, Zod 3 files | `zod-write` |
| A verdict on existing React or form code | `react-review` |
| Remote data the form edits, mutations and cache invalidation | `tanstack-query` |
| Writing a custom Hook around a form | `react-hook` |
| Render cost outside the form's own reads | `react-best-practices` |
| Schemas generated from a Drizzle table | No skill (`DRZ-ZOD-*`) |
| Choosing test levels and cases | `test-design` |
