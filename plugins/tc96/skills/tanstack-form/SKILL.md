---
name: tanstack-form
description: Writes, fixes and tests TanStack Form 1.x forms in React (@tanstack/react-form) with Zod 4 schemas, rules checked on 1.33.6. Not for choosing native vs a form library or who owns submit state (react-form), nor remote data (tanstack-query).
tags:
  - skill
  - tanstack-form
  - react
  - forms
  - zod
rules:
  - REACT-FRM
---

# tanstack-form

Write or change one form built with `@tanstack/react-form`: its values and defaults, its fields,
when and how it validates (with a Zod schema where there is one), lists of rows, what re-renders,
the submit, server errors and reset, shared field components, and the tests that prove it. Every
fact about the library that more than one skill needs lives in `references/`; other skills point
there.

## References

Read the section a step names, whole, when the step is reached. Each rule file in
`references/rules/` has a front matter `since:`, the first `@tanstack/react-form` version where
its Good form works, and `docs:`, the pages behind it.

| File | Holds | Read at |
| --- | --- | --- |
| [project.md](references/project.md) | which TanStack Form, Zod and React the project has, what arrived when, the project's checks, the report, what needs the person's yes | step 1 (§§ 1-2), step 4 (§ 4), step 5 (§ 2), § Report (§ 3) |
| `references/rules/` | one rule per file: reason, Bad, Good, notes; the index is step 3 | step 3 |
| [api-form.md](references/api-form.md) | `useForm` / `formOptions` options, form state, form methods, `form.Subscribe`, `form.FormGroup` | step 4, for a name or a behaviour |
| [api-field.md](references/api-field.md) | `form.Field` props, field state and meta, field methods, array helpers, listeners, linked fields | step 4, for a name or a behaviour |
| [validation.md](references/validation.md) | when each validator runs, what it returns, Standard Schema with Zod and the Zod pointers, async, dynamic validation | step 4, for any validator |
| [composition.md](references/composition.md) | `createFormHook`, pre-bound components, `withForm`, `withFieldGroup`, the context fallback | step 4, when the form is shared or split |
| [testing.md](references/testing.md) | what to test where, DOM setup, component tests, form logic without React | step 5 |
| `scripts/tsf_version.py` | the check of project.md § 1 | step 1 |
| project `docs/foundations/` and `docs/stack/` | the rules in force for the prefixes in `rules:`; the plugin note is the fallback | before the first step |

## When this skill stops or hands over

| Case | Do |
| --- | --- |
| A question only ("why does my error show `[object Object]`?") | Find the rule in step 3 or the row in the Symptoms table and answer from it with its ID; a question about a name or a behaviour is answered from api-form.md, api-field.md or validation.md. Write nothing. |
| Native form or a form library; who owns "saving" (`isSubmitting` or a mutation's `isPending`); where a non-field server failure is shown; whether a successful submit resets or closes | `react-form` decides; this skill then writes it with TanStack Form. |
| The record the form edits: fetching, caching, the mutation and what it invalidates | `tanstack-query`. |
| The step of a wizard or a filter kept in the URL | `tanstack-router`. |
| The schema itself: its checks, messages, transforms, types | `zod-write`; this skill only wires the schema into the form (validation.md § Standard Schema). |
| A verdict on existing code or a PR | `react-review`. |
| `@tanstack/react-form` missing, 2.x, or the task needs another version | Stop and ask as project.md § 1 and § 4 say. |
| `tsconfig.json` is not strict, or missing | Do as project.md § 2 row 1 says. |
| `python3` is missing or older than 3.8 | Read the versions by hand, as the last row of project.md § 1's "Then, per project" table says. |
| The project's doc for a prefix in `rules:` has another major version, or lists the rule in `local-changes` | Follow the project and report the difference. |

## Steps

Enter at the step the request needs; every entry starts with step 1.

| Request | Run |
| --- | --- |
| Write a new form | steps 1 to 5, then § Report |
| Add or change fields, validation or submit in a form | steps 1, 3, 4, 5, then § Report |
| Fix a form that misbehaves | step 1; the Symptoms table below; then steps 3 to 5 with the rule it names; § Report |
| Share field UI or split a large form | step 1; composition.md; steps 3 to 5; § Report |
| Write tests for an existing form | steps 1 and 5, then § Report |

Symptoms, the first match wins:

| The form | Rule |
| --- | --- |
| shows `[object Object]`, or errors on fields the user has not reached | [TSF-FIELD-02](references/rules/field-error-display.md) |
| keeps "does not match" after the other field was fixed | [TSF-FIELD-03](references/rules/field-linked-fields.md) |
| shows a stale value, button state or total | [TSF-STATE-01](references/rules/state-subscribe-with-selector.md) |
| sends strings or untrimmed text where the schema transforms them | [TSF-VAL-02](references/rules/val-parse-on-submit.md) |
| submits invalid data with an `onDynamic` schema | [TSF-VAL-04](references/rules/val-timing.md) |
| unlocks the button while still saving, or reloads the page on submit | [TSF-SUBMIT-01](references/rules/submit-handle-submit.md) |
| ignores the loaded record, or saves blanks over it | [TSF-CORE-03](references/rules/core-remote-initial-values.md) |
| shows the old values after a save, or "unsaved changes" with none | [TSF-SUBMIT-03](references/rules/submit-reset.md), [TSF-STATE-03](references/rules/state-unsaved-changes.md) |
| never runs a blur check | [TSF-FIELD-01](references/rules/field-wire-handlers.md) |
| shows a server error that never goes away, or none on an array row | [TSF-SUBMIT-02](references/rules/submit-server-errors.md) |
| cannot be submitted again although every shown field is valid | api-form.md § Methods, the paragraph after the table |

1. **Read the project.** Do [project.md](references/project.md) §§ 1-2 on every file the task
   touches, and write down the versions it reports. For each schema file, do the Zod check that
   validation.md § Standard Schema points to.
2. **Decide what the form holds.** Name the values type (from the schema's `z.input` when there
   is a schema), the starting values, and where they come from: empty for a create form, the
   loaded record for an edit form, passed in only once loaded
   ([TSF-CORE-01](references/rules/core-typed-default-values.md),
   [TSF-CORE-03](references/rules/core-remote-initial-values.md)). The schema is written with the
   `zod-write`'s rules; the decisions in the second row of § When this skill stops or hands over
   come from `react-form`.
3. **Pick the rules.** Read every rule whose row matches the code; the first column is what the
   code does or needs.

   | The code | Rule |
   | --- | --- |
   | creates a form (`useForm`, `useAppForm`) | [TSF-CORE-01](references/rules/core-typed-default-values.md) |
   | uses the same values, schema or defaults in more than one component or test | [TSF-CORE-02](references/rules/core-share-form-options.md) |
   | edits a record that is loaded asynchronously | [TSF-CORE-03](references/rules/core-remote-initial-values.md) |
   | renders an input for a field | [TSF-FIELD-01](references/rules/field-wire-handlers.md) |
   | renders a field's errors | [TSF-FIELD-02](references/rules/field-error-display.md) |
   | checks one field against another (password and confirm, start and end) | [TSF-FIELD-03](references/rules/field-linked-fields.md) |
   | validates with a schema, or with checks a shared schema already has | [TSF-VAL-01](references/rules/val-one-schema.md) |
   | sends the values somewhere from `onSubmit`, and the schema transforms or defaults them | [TSF-VAL-02](references/rules/val-parse-on-submit.md) |
   | checks a value against the server while the user types | [TSF-VAL-03](references/rules/val-async-debounce.md) |
   | decides when errors appear (on blur, after the first submit, live) | [TSF-VAL-04](references/rules/val-timing.md) |
   | edits a list of rows | [TSF-ARRAY-01](references/rules/array-field-helpers.md) |
   | shows form state outside a field (button, total, preview, banner) | [TSF-STATE-01](references/rules/state-subscribe-with-selector.md) |
   | changes another field or saves a draft when a field changes | [TSF-STATE-02](references/rules/state-listeners-for-side-effects.md) |
   | shows "unsaved changes" or enables Save only after a change | [TSF-STATE-03](references/rules/state-unsaved-changes.md) |
   | submits | [TSF-SUBMIT-01](references/rules/submit-handle-submit.md) |
   | receives field errors from the server | [TSF-SUBMIT-02](references/rules/submit-server-errors.md) |
   | resets after a save, or has a Discard / Reset button | [TSF-SUBMIT-03](references/rules/submit-reset.md) |
   | repeats field markup across forms | [TSF-COMP-01](references/rules/comp-form-hook.md) |
   | passes a form into a section component | [TSF-COMP-02](references/rules/comp-split-with-form.md) |
   | is a test of a form component | [TSF-TEST-01](references/rules/test-await-async.md) |

4. **Write the change.** Write the Good form of each rule from step 3. Take every option, method
   and prop from api-form.md, api-field.md, validation.md or composition.md, never from memory.
   When the installed version is older than a rule's `since:`, use the rule's Notes for an older
   form; when there is none, ask to upgrade as project.md § 4 says. Write schema changes with the
   `zod-write`'s rules and list them on the `Zod:` line of the report. Adding a package, changing
   a version or a `tsconfig.json` asks first (project.md § 4).
5. **Prove it.**

   | Check | How | Passes when |
   | --- | --- | --- |
   | Types | the type check command of project.md § 2 | exit 0, with no `any` or cast added to silence a form type |
   | Tests | a component test per behaviour the change adds, written as testing.md says, run with the test command of project.md § 2 | exit 0; and with the rule broken once (the `handleBlur` removed, the `parse` removed, the `isTouched` gate removed), the test for it fails; then restore the code |
   | No DOM in the project | the form-logic tests of testing.md § Form logic without React | exit 0; the missing component tests are named under `Open` with the ask of project.md § 4 |

   A check that cannot run goes into the report as `not run`, with why.

## Report

As [project.md](references/project.md) § 3 says.

## Related skills

| Situation | Skill |
| --- | --- |
| Native form or form library; the owner of "saving"; reset or close after a submit; non-field server failures | `react-form` |
| The Zod schema the form validates with | `zod-write` |
| Fetching the record, the mutation, invalidation | `tanstack-query` |
| URL state, route loaders, a wizard step in the URL | `tanstack-router` |
| A verdict on a diff or a PR | `react-review` |
| Choosing test levels and cases before writing form tests | `test-design` |
