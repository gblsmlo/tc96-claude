---
description: Test setup with bun and happy-dom, what to test, a submit test and hook-level tests.
docs:
  - https://react-hook-form.com/advanced-usage#TestingForm
  - https://bun.sh/docs/test/dom
  - https://testing-library.com/docs/react-testing-library/api
---

# Testing forms

Scope: tests for a react-hook-form 7.x form, run with `bun test`,
`@testing-library/react` 16, `@testing-library/user-event` 14 and happy-dom.
Every example below ran green on react-hook-form 7.93.0, @hookform/resolvers
7.0.22, zod 4.6.7 and react 19.3.1. Tests of the schema alone (valid and
invalid tables, boundaries) are `../../zod/references/testing-schemas.md`; this
file tests the form around it.

## Setup

Adding the packages needs the yes of `project.md § 4`. With bun, register
the DOM in a preload file:

```ts
// happydom.ts
import { GlobalRegistrator } from "@happy-dom/global-registrator";
GlobalRegistrator.register();
```

```toml
# bunfig.toml
[test]
preload = ["./happydom.ts"]
```

Call `cleanup` after each test (`afterEach(cleanup)` from
`@testing-library/react`): bun does not do it for you. With Vitest, set
`environment: "jsdom"` or `"happy-dom"` instead.

## What to test

| Behaviour | Test |
| --- | --- |
| valid input reaches the submit handler as the schema's output | type, submit, assert the handler's argument |
| an invalid field shows its message, tied to the input | submit, find the message, assert the input's `aria-describedby` is its `id` |
| a cross-field error lands on the right field | fill both, submit, assert the message next to that field |
| a server error reaches the form | make the save function reject, assert the field or root message |
| the form resets only after success | resolve and reject the save function, assert the inputs |
| a field array adds, removes and submits rows | click the buttons, submit, assert the array |
| a component re-renders only when it should | count renders with a probe component (below) |

Query by role and label (`getByRole("textbox", { name: "Email" })`), the way
a user finds the field; an input without a label cannot be found that way,
which is `rules/a11y-label-every-field.md` failing.

## A submit test

```tsx
import { afterEach, expect, test } from "bun:test";
import { cleanup, render, screen, waitFor } from "@testing-library/react";
import userEvent from "@testing-library/user-event";
import { useForm } from "react-hook-form";
import { zodResolver } from "@hookform/resolvers/zod";
import { z } from "zod";

afterEach(cleanup);

const signupSchema = z.object({
  email: z.email({ error: "Enter a valid email" }),
  age: z.string().transform(Number).pipe(z.number().int().min(18, { error: "You must be 18" })),
});

function SignupForm({ onSave }: { onSave: (data: z.output<typeof signupSchema>) => void }) {
  const { register, handleSubmit, formState: { errors } } = useForm({
    resolver: zodResolver(signupSchema),
    defaultValues: { email: "", age: "" },
  });
  return (
    <form onSubmit={handleSubmit(onSave)}>
      <label htmlFor="email">Email</label>
      <input id="email" {...register("email")} aria-invalid={errors.email ? true : undefined}
        aria-describedby={errors.email ? "email-error" : undefined} />
      {errors.email && <p id="email-error" role="alert">{errors.email.message}</p>}
      <label htmlFor="age">Age</label>
      <input id="age" {...register("age")} />
      {errors.age && <p role="alert">{errors.age.message}</p>}
      <button>Save</button>
    </form>
  );
}

test("submits the parsed output", async () => {
  const saved: z.output<typeof signupSchema>[] = [];
  const user = userEvent.setup();
  render(<SignupForm onSave={(data) => { saved.push(data); }} />);
  await user.type(screen.getByRole("textbox", { name: "Email" }), "ana@example.com");
  await user.type(screen.getByRole("textbox", { name: "Age" }), "30");
  await user.click(screen.getByRole("button", { name: "Save" }));
  await waitFor(() => expect(saved).toEqual([{ email: "ana@example.com", age: 30 }]));
});

test("shows the message tied to the field and does not submit", async () => {
  const saved: unknown[] = [];
  const user = userEvent.setup();
  render(<SignupForm onSave={(data) => { saved.push(data); }} />);
  await user.type(screen.getByRole("textbox", { name: "Email" }), "nope");
  await user.click(screen.getByRole("button", { name: "Save" }));
  const alert = await screen.findByText("Enter a valid email");
  expect(screen.getByRole("textbox", { name: "Email" }).getAttribute("aria-describedby")).toBe(alert.id);
  expect(saved).toEqual([]);
});
```

`user.type` and `user.click` are async: `await` each, and wait for the
submit with `waitFor` or a `findBy*` query, since validation is async.

## Testing a hook-level fact

`renderHook(() => useForm(...))` gives the form methods, but `formState`
only updates for what the callback read during render. Read it there:

```tsx
import { act, renderHook } from "@testing-library/react";
import { expect, test } from "bun:test";
import { useForm } from "react-hook-form";

test("setError inside onValid makes the submit unsuccessful", async () => {
  const { result } = renderHook(() => {
    const form = useForm({ defaultValues: { email: "" } });
    const { errors, isSubmitSuccessful } = form.formState;
    void errors; void isSubmitSuccessful;
    return form;
  });
  await act(() => result.current.handleSubmit(async () => {
    result.current.setError("email", { type: "server", message: "taken" });
  })());
  expect(result.current.formState.isSubmitSuccessful).toBe(false);
  expect(result.current.formState.errors.email?.message).toBe("taken");
});
```

Without the read in the callback, `errors.email` stays `undefined`: that is
`rules/core-read-formstate-in-render.md` showing up in a test.

## Counting renders

To prove a read is isolated (`rules/perf-no-root-watch.md`), render a probe
that counts its own renders, type, and assert the count of the parts that
must not move. Keep the assertion relative ("the root rendered once"), not a
fixed total, which changes with React and library versions.

## What to avoid

| Avoid | Because |
| --- | --- |
| `fireEvent.change` for typing | it skips the key, focus and blur events that `mode` and `touchedFields` depend on; use `user-event` |
| asserting on `formState` through a ref or a spy | the test passes while the UI is stale; assert what the user sees |
| mocking `useForm` | the test then checks the mock; render the real form |
| a snapshot of the whole form | it fails on any markup change and names no rule |
| asserting a message by its full text when the schema owns it | import the message constant or match by role; the zod skill owns the text |
