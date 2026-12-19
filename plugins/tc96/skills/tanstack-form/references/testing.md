---
description: "What to test at which level, the DOM setup, component tests and form logic tests without React."
docs:
  - https://tanstack.com/form/latest/docs/framework/react/guides/validation
  - https://tanstack.com/form/latest/docs/reference/classes/FormApi
  - https://testing-library.com/docs/react-testing-library/intro
  - https://bun.sh/docs/test/dom
---

# Testing forms

Scope: tests for code written with `@tanstack/react-form` 1.33.6. Every example below ran under
`bun test` 1.4 with `happy-dom` 21.0.4 and `@testing-library/react` 16.3.3, React 19.3.1.

## What to test where

| Behaviour | Test | Where |
| --- | --- | --- |
| the schema accepts and rejects the right values | schema test, no form | `../../zod/references/testing-schemas.md` |
| an error shows after interaction, with its message | component test | § Component tests |
| the submit sends the parsed values; a blocked submit sends nothing | component test | § Component tests |
| a server error lands on its field and clears on edit | component test, or form logic | both sections |
| listeners, linked fields, array helpers, reset | form logic | § Form logic without React |

The rule for the component tests: `rules/test-await-async.md`.

## Setup

`bunfig.toml` preloads a file that registers the DOM:

```toml
[test]
preload = ["./happydom.ts"]
```

```ts
// happydom.ts
import { GlobalRegistrator } from "@happy-dom/global-registrator";

GlobalRegistrator.register();
```

Each test file unmounts between tests with `afterEach(cleanup)` from `@testing-library/react`.
Under Vitest the same tests run with `environment: "jsdom"` or `"happy-dom"` in its config.
Adding these packages needs the yes of `project.md § 4`.

## Component tests

```tsx
import { afterEach, expect, mock, test } from "bun:test";
import { cleanup, fireEvent, render, screen, waitFor } from "@testing-library/react";

afterEach(cleanup);

const contactSchema = z.object({ email: z.email({ error: "Enter a valid email" }) });

function ContactForm({ onSave }: { onSave: (value: { email: string }) => Promise<void> }) {
  const form = useForm({
    defaultValues: { email: "" },
    validators: { onBlur: contactSchema },
    onSubmit: async ({ value }) => onSave(contactSchema.parse(value)),
  });
  return (
    <form onSubmit={(e) => { e.preventDefault(); e.stopPropagation(); void form.handleSubmit(); }}>
      <form.Field name="email">
        {(field) => (
          <label>
            Email
            <input value={field.state.value} onBlur={field.handleBlur} onChange={(e) => field.handleChange(e.target.value)} />
            {field.state.meta.isTouched && field.state.meta.errors.length > 0 && (
              <em role="alert">{field.state.meta.errors.map((error) => error?.message).join(", ")}</em>
            )}
          </label>
        )}
      </form.Field>
      <button type="submit">Save</button>
    </form>
  );
}

test("blocks an invalid submit and shows the error", async () => {
  const onSave = mock(async (_value: { email: string }) => {});
  render(<ContactForm onSave={onSave} />);
  fireEvent.click(screen.getByRole("button", { name: "Save" }));
  expect((await screen.findByRole("alert")).textContent).toBe("Enter a valid email");
  expect(onSave).not.toHaveBeenCalled();
});

test("saves a valid email", async () => {
  const onSave = mock(async (_value: { email: string }) => {});
  render(<ContactForm onSave={onSave} />);
  fireEvent.change(screen.getByLabelText("Email"), { target: { value: "ana@example.com" } });
  fireEvent.click(screen.getByRole("button", { name: "Save" }));
  await waitFor(() => expect(onSave).toHaveBeenCalledWith({ email: "ana@example.com" }));
});
```

Async validators with a debounce need nothing special: `findBy…` and `waitFor` retry until their
default timeout (1000 ms), longer than a typical debounce. For a longer debounce, pass
`{ timeout }` to them.

## Form logic without React

`FormApi` and `FieldApi` run without a DOM. A form must be `mount()`ed before use, and a field's
own validators and listeners run only on a mounted `FieldApi`; `mode="array"` is a React prop, not
a `FieldApi` option.

```ts
import { expect, test } from "bun:test";

test("a server error clears when the field is edited", async () => {
  const form = new FormApi({
    defaultValues: { email: "ana@example.com" },
    onSubmit: async ({ formApi }) => {
      formApi.setErrorMap({ onSubmit: { fields: { email: "Email taken" } } });
    },
  });
  form.mount();
  const email = new FieldApi({ form, name: "email" });
  email.mount();

  await form.handleSubmit();
  expect(email.state.meta.errors.map(String)).toEqual(["Email taken"]);

  email.handleChange("bea@example.com");
  expect(email.state.meta.errors).toEqual([]);
});
```

## What to avoid

| Avoid | Because | Instead |
| --- | --- | --- |
| asserting right after `fireEvent.click` on submit | `handleSubmit` is async | `await waitFor(…)` or `await screen.findBy…` |
| `form.setFieldValue` in a component test | skips the input's wiring | `fireEvent.change` and `fireEvent.blur` on the input |
| asserting on `errors.join(", ")` text | schema errors are objects | assert on the rendered message |
| testing every schema rule through the form | slow, and duplicates the schema's tests | schema tests; one form test per wiring path |
| snapshotting the whole form | breaks on markup changes, says nothing about behaviour | assert on roles, labels and calls |
