---
id: TSF-TEST-01
title: Drive form tests through events and await what the form does next
since: "1.0"
docs:
  - https://tanstack.com/form/latest/docs/framework/react/guides/validation
  - https://tanstack.com/form/latest/docs/framework/react/guides/submission-handling
---

# Drive form tests through events and await what the form does next

`form.handleSubmit()` is async even when every validator is sync, and async validators wait for
their debounce. A test that clicks "Save" and asserts on the next line checks a submit that has not
run yet; one that calls the component's internals (`form.setFieldValue`) skips the wiring the test
exists to prove (`handleChange`, `handleBlur`, the error markup). Fire the user's events and wait
for the result with `findBy…` or `waitFor`.

## Bad

```tsx
import { expect, mock, test } from "bun:test";
import { fireEvent, render, screen } from "@testing-library/react";

declare function ContactForm(props: { onSave: (value: { email: string }) => Promise<void> }): React.JSX.Element;

test("saves the email", () => {
  const onSave = mock(async (_value: { email: string }) => {});
  render(<ContactForm onSave={onSave} />);
  fireEvent.change(screen.getByLabelText("Email"), { target: { value: "ana@example.com" } });
  fireEvent.click(screen.getByRole("button", { name: "Save" }));
  expect(onSave).toHaveBeenCalledWith({ email: "ana@example.com" }); // fails: submit has not run yet
});
```

## Good

```tsx
import { expect, mock, test } from "bun:test";
import { fireEvent, render, screen, waitFor } from "@testing-library/react";

declare function ContactForm(props: { onSave: (value: { email: string }) => Promise<void> }): React.JSX.Element;

test("shows the email error after blur", async () => {
  render(<ContactForm onSave={async () => {}} />);
  const email = screen.getByLabelText("Email");
  fireEvent.change(email, { target: { value: "ana" } });
  fireEvent.blur(email);
  expect((await screen.findByRole("alert")).textContent).toBe("Enter a valid email");
});

test("saves the email", async () => {
  const onSave = mock(async (_value: { email: string }) => {});
  render(<ContactForm onSave={onSave} />);
  fireEvent.change(screen.getByLabelText("Email"), { target: { value: "ana@example.com" } });
  fireEvent.click(screen.getByRole("button", { name: "Save" }));
  await waitFor(() => expect(onSave).toHaveBeenCalledWith({ email: "ana@example.com" }));
});
```

## Notes

- Setup (DOM environment, cleanup) and a form-logic test without React: `../testing.md`.
- Each case named in the Bad/Good rules this form follows gets a test: the error appears only
  after interaction, the submit sends the parsed values, a server error lands on its field.
- The schema's own rules are tested on the schema, not through the form:
  `../../../zod/references/testing-schemas.md`.
