---
id: ZOD-REFINE-03
title: Put cross-field checks on the object and set the issue path
since: "4.0"
docs:
  - https://zod.dev/api#refine
---

# Put cross-field checks on the object and set the issue path

A rule that compares two fields (password and confirmation, start and end date) can only run on the
object that holds both. Without a `path`, the issue lands on the object itself (`path: []`), so form
libraries show it nowhere or as a generic form error. Set `path` to the field the user must fix, and
use `.superRefine()` when one pass can find several problems.

## Bad

```ts
const signupSchema = z
  .object({ email: z.email(), password: z.string().min(8), confirm: z.string() })
  .refine((d) => d.password === d.confirm, "Passwords do not match");

declare const form: unknown;
const r = signupSchema.safeParse(form);
// issue.path is [] -> z.flattenError puts it in formErrors, not fieldErrors.confirm
```

The message is not attached to the `confirm` input, and a separate check on the `password` field
cannot see `confirm` at all.

## Good

```ts
const signupSchema = z
  .object({ email: z.email(), password: z.string().min(8), confirm: z.string() })
  .refine((d) => d.password === d.confirm, {
    error: "Passwords do not match",
    path: ["confirm"],
  });

const bookingSchema = z
  .object({ checkIn: z.iso.date(), checkOut: z.iso.date(), guests: z.number().int() })
  .superRefine((b, ctx) => {
    if (b.checkOut <= b.checkIn) {
      ctx.addIssue({ code: "custom", path: ["checkOut"], message: "Check-out must be after check-in" });
    }
    if (b.guests > 8) {
      ctx.addIssue({ code: "too_big", origin: "number", maximum: 8, path: ["guests"], message: "At most 8 guests" });
    }
  });
```

Each issue carries the field path, so `z.flattenError(err).fieldErrors.confirm` (or `.checkOut`,
`.guests`) holds the message.

## When the object-level check runs

Tested on 4.6.7 with the `signupSchema` schema above:

| Input | Object refine runs? | Issues returned |
| --- | --- | --- |
| `email: "nope"`, passwords differ | yes | `invalid_format` at `email`, `custom` at `confirm` |
| `email: 42`, passwords differ | no | only `invalid_type` at `email` |
| `confirm` missing | no | only `invalid_type` at `confirm` |

A field that fails a check such as `.min()` or a format leaves a continuable issue, and the object
refinement still runs. A field with the wrong type leaves an aborting issue, and the object
refinement is skipped, because the value it would receive does not match the type.

To run the comparison whenever the fields it reads are valid, pass `when`:

```ts
const baseSchema = z.object({ email: z.email(), password: z.string().min(8), confirm: z.string() });

const signupSchema = baseSchema.refine((d) => d.password === d.confirm, {
  error: "Passwords do not match",
  path: ["confirm"],
  when(payload) {
    return baseSchema.pick({ password: true, confirm: true }).safeParse(payload.value).success;
  },
});
```

With `when`, `{ email: 42, password: "abcdefgh", confirm: "x" }` reports both the `email` type
error and the password mismatch.

## Notes

- `when` receives the parse payload (`payload.value`, `payload.issues`) and must return a boolean.
  The docs call it a power-user option: if it returns `true` while the fields are the wrong type,
  your callback receives bad data and may throw.
- `.superRefine()` also accepts `{ when }` as its second argument.
- Zod 3 form: `.refine(fn, { message, path })`; `message` still works in v4 but is deprecated in
  favour of `error`.
